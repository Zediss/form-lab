import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account.dart';
import 'demo.dart';
import 'member.dart';
import 'lessons.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FormLab(await SharedPreferences.getInstance()));
}

class FormLab extends StatefulWidget {
  final SharedPreferences prefs;
  const FormLab(this.prefs, {super.key});
  @override
  State<FormLab> createState() => _FormLabState();
}

class _FormLabState extends State<FormLab> {
  bool confirmProfile = false;
  late String? user = widget.prefs.getString('session');
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Form Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          fontFamily: 'Inter',
          scaffoldBackgroundColor: const Color(0xff202124),
          colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xffbbec85),
                  brightness: Brightness.dark)
              .copyWith(
                  primary: const Color(0xffc4ee96),
                  onPrimary: const Color(0xff17220d),
                  surface: const Color(0xff2c2e32),
                  onSurface: const Color(0xfff6f7f8),
                  onSurfaceVariant: const Color(0xffd3d5d9)),
          appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xff202124),
              foregroundColor: Colors.white),
          inputDecorationTheme: const InputDecorationTheme(
              filled: true,
              fillColor: Color(0xff303236),
              labelStyle: TextStyle(color: Color(0xffd9dcdf)),
              border: OutlineInputBorder()),
          cardTheme: const CardTheme(
              color: Color(0xff303236), surfaceTintColor: Colors.transparent),
          navigationBarTheme: const NavigationBarThemeData(
              backgroundColor: Color(0xff292a2d),
              indicatorColor: Color(0xff486137))),
      home: user == null
          ? AccountPage(
              widget.prefs,
              (id) => setState(() {
                    user = id;
                    confirmProfile = true;
                  }))
          : confirmProfile || Member(widget.prefs, user!).profile.isEmpty
              ? ProfileForm(Member(widget.prefs, user!),
                  () => setState(() => confirmProfile = false))
              : LibraryPage(user!, widget.prefs, () async {
                  await widget.prefs.remove('session');
                  if (mounted) {
                    setState(() => user = null);
                  }
                }));
}

class LibraryPage extends StatefulWidget {
  final String user;
  final SharedPreferences prefs;
  final VoidCallback logout;
  final String? group;
  const LibraryPage(this.user, this.prefs, this.logout,
      {this.group, super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  String query = '';
  int tab = 0;
  bool get savedOnly => tab == 1;
  late final member = Member(widget.prefs, widget.user);
  bool opening = false;
  List<String> read(String field) =>
      widget.prefs.getStringList('${widget.user}/$field') ?? [];
  Future<void> toggle(String field, String title) async {
    final values = read(field).toSet();
    if (!values.remove(title)) {
      values.add(title);
    }
    await widget.prefs.setStringList('${widget.user}/$field', values.toList());
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> open(Lesson lesson) async {
    if (opening) return;
    opening = true;
    try {
      await member.visit(lesson);
      if (!mounted) return;
      setState(() {});
      if (!member.owns(lesson)) {
        final cost = member.price(lesson);
        final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                    title: Text(lesson.title),
                    content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                              height: 90,
                              width: double.infinity,
                              child: ExerciseImage(lesson)),
                          Text(lesson.target),
                          const SizedBox(height: 12),
                          Text('Workout price · ${money(cost)}'),
                          Text('Practice balance · ${money(member.balance)}'),
                          Text(member.balance >= cost
                              ? 'After purchase · ${money(member.balance - cost)}'
                              : 'You need ${money(cost - member.balance)} more to buy this workout.')
                        ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Back')),
                      FilledButton(
                          onPressed: member.balance < cost
                              ? null
                              : () => Navigator.pop(ctx, true),
                          child: const Text('Buy workout'))
                    ]));
        if (confirmed != true || !mounted) return;
        if (!await member.buy(lesson)) {
          throw StateError('Purchase failed');
        }
        if (!mounted) return;
        setState(() {});
      }
      final result = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  LessonPage(lesson, read('learned').contains(lesson.title))));
      if (result == true && mounted) await toggle('learned', lesson.title);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not save this change. Try again.')));
      }
    } finally {
      opening = false;
    }
  }

  Future<void> openGroup(String group) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => LibraryPage(
                widget.user, widget.prefs, widget.logout,
                group: group)));
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final saved = read('saved'), learned = read('learned');
    final browse = group == null && tab == 0 && query.trim().isEmpty;
    final catalog = tab == 3
        ? member.recent
            .expand((title) => lessons.where((l) => l.title == title))
        : lessons;
    final matches = catalog.where((l) =>
        (tab != 2 || member.owns(l)) &&
        (group == null || l.group == group) &&
        (!savedOnly || saved.contains(l.title)) &&
        '${l.title} ${l.group} ${l.target}'
            .toLowerCase()
            .contains(query.trim().toLowerCase()));
    return Scaffold(
        appBar: AppBar(
            title: Text(group ?? 'Form Lab',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              if (group == null)
                IconButton(
                    onPressed: widget.logout,
                    tooltip: 'Sign out',
                    icon: const Icon(Icons.logout))
            ]),
        bottomNavigationBar: group != null
            ? null
            : NavigationBar(
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() {
                      tab = i;
                      query = "";
                    }),
                destinations: const [
                    NavigationDestination(
                        icon: Icon(Icons.grid_view_rounded), label: 'Library'),
                    NavigationDestination(
                        icon: Icon(Icons.bookmark_outline), label: 'Saved'),
                    NavigationDestination(
                        icon: Icon(Icons.shopping_bag_outlined),
                        label: 'Purchased'),
                    NavigationDestination(
                        icon: Icon(Icons.history), label: 'Recent')
                  ]),
        body: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                    children: [
                      if (browse)
                        ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Stack(
                                alignment: Alignment.bottomLeft,
                                children: [
                                  Image.asset('assets/cover.jpg',
                                      height: 200,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      alignment: const Alignment(0, -0.25)),
                                  Container(
                                      height: 200,
                                      decoration: const BoxDecoration(
                                          gradient: LinearGradient(colors: [
                                        Color(0xe711211d),
                                        Color(0x0011211d)
                                      ]))),
                                  Padding(
                                      padding: const EdgeInsets.all(22),
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text('Movement\nlibrary',
                                                style: TextStyle(
                                                    fontSize: 36,
                                                    height: 1,
                                                    fontWeight: FontWeight.w900,
                                                    color: Colors.white)),
                                            const SizedBox(height: 12),
                                            Text(
                                                '${learned.length} / ${lessons.length} lessons learned',
                                                style: const TextStyle(
                                                    color: Color(0xffd5ff96)))
                                          ]))
                                ])),
                      const SizedBox(height: 12),
                      if (group == null)
                        Card(
                            child: ListTile(
                                leading:
                                    const Icon(Icons.account_circle_outlined),
                                title: Text(widget.user),
                                subtitle: Text(
                                    '${member.summary}\nPractice wallet · ${money(member.balance)}'),
                                isThreeLine: true,
                                trailing: const Icon(Icons.edit_outlined),
                                onTap: () async {
                                  await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (ctx) => ProfileForm(member,
                                              () => Navigator.pop(ctx))));
                                  if (mounted) setState(() {});
                                })),
                      TextField(
                          key: ValueKey(tab),
                          onChanged: (value) => setState(() => query = value),
                          decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.search),
                              labelText: 'Find an exercise or muscle',
                              filled: true,
                              fillColor: const Color(0xff303236),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16)))),
                      const SizedBox(height: 18),
                      Text(
                          browse
                              ? 'Muscle groups'
                              : tab == 2
                                  ? 'Purchased workouts'
                                  : tab == 3
                                      ? 'Recently viewed'
                                      : savedOnly
                                          ? 'Saved exercises'
                                          : group == null
                                              ? 'Search results'
                                              : 'Exercises',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 12),
                      if (browse)
                        LayoutBuilder(builder: (context, box) {
                          final wide = box.maxWidth >= 540;
                          return Wrap(spacing: 12, runSpacing: 12, children: [
                            for (final name in groups)
                              SizedBox(
                                  width: wide
                                      ? (box.maxWidth - 12) / 2
                                      : box.maxWidth,
                                  child: GroupCard(name,
                                      onTap: () => openGroup(name)))
                          ]);
                        })
                      else ...[
                        if (matches.isEmpty)
                          Text(tab == 2 && !lessons.any(member.owns)
                              ? 'Your purchased workouts will appear here.'
                              : tab == 3 && member.recent.isEmpty
                                  ? 'Open a workout to start your viewing history.'
                                  : savedOnly && saved.isEmpty
                                      ? 'Bookmark an exercise to find it here.'
                                      : 'No exercises match this search.'),
                        for (final lesson in matches)
                          Card(
                              clipBehavior: Clip.antiAlias,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                  onTap: () => open(lesson),
                                  child: Row(children: [
                                    SizedBox(
                                        width: 100,
                                        height: 100,
                                        child: ExerciseImage(lesson)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(lesson.title,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 18)),
                                          Text(lesson.target),
                                          Text(
                                              member.owns(lesson)
                                                  ? "Purchased"
                                                  : money(member.price(lesson)),
                                              style: TextStyle(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primary)),
                                          if (learned.contains(lesson.title))
                                            const Text('✓ Learned')
                                        ])),
                                    IconButton(
                                        tooltip: saved.contains(lesson.title)
                                            ? 'Remove bookmark'
                                            : 'Save lesson',
                                        onPressed: () =>
                                            toggle('saved', lesson.title),
                                        icon: Icon(saved.contains(lesson.title)
                                            ? Icons.bookmark
                                            : Icons.bookmark_outline))
                                  ])))
                      ]
                    ]))));
  }
}

class ExerciseImage extends StatelessWidget {
  final Lesson lesson;
  const ExerciseImage(this.lesson, {super.key});
  @override
  Widget build(BuildContext context) {
    final file = photos[lesson.title];
    if (file != null) {
      return Image.asset('assets/$file.jpg',
          fit: BoxFit.contain, colorBlendMode: BlendMode.multiply);
    }
    return ColoredBox(
        color: const Color(0xff163a34),
        child: FittedBox(
            child: SizedBox(
                width: 220,
                height: 170,
                child: CustomPaint(
                    painter: PosePainter(
                        lesson, const AlwaysStoppedAnimation(0.8))))));
  }
}

class GroupCard extends StatelessWidget {
  final String name;
  final VoidCallback onTap;
  const GroupCard(this.name, {required this.onTap, super.key});
  @override
  Widget build(BuildContext context) {
    final items = lessons.where((l) => l.group == name);
    final color = const [
      Color(0xffd3eac0),
      Color(0xfffae2c8),
      Color(0xffc8e7e7),
      Color(0xffddd9f3)
    ][groups.indexOf(name)];
    return Material(
        color: const Color(0xff303236),
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
            onTap: onTap,
            child: Row(children: [
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                                const [
                                  Icons.fitness_center,
                                  Icons.center_focus_strong,
                                  Icons.directions_walk,
                                  Icons.accessibility_new
                                ][groups.indexOf(name)],
                                color: color,
                                size: 20),
                            const SizedBox(height: 4),
                            Text(name,
                                style: const TextStyle(
                                    fontSize: 23, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            Text('${items.length} exercises  →')
                          ]))),
              SizedBox(
                  width: 108, height: 110, child: ExerciseImage(items.first))
            ])));
  }
}

class LessonPage extends StatelessWidget {
  final Lesson lesson;
  final bool learned;
  const LessonPage(this.lesson, this.learned, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(lesson.title)),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(padding: const EdgeInsets.all(20), children: [
                Text(lesson.target,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                MovementDemo(lesson),
                for (final step in [
                  ('Set up', lesson.setup, Icons.adjust),
                  ('Move', lesson.action, Icons.play_circle_outline),
                  ('Form check', lesson.tip, Icons.check_circle_outline)
                ])
                  Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(step.$3,
                                  size: 20,
                                  color: Theme.of(context).colorScheme.primary),
                              const SizedBox(width: 8),
                              Text(step.$1,
                                  style: Theme.of(context).textTheme.titleLarge)
                            ]),
                            Text(step.$2)
                          ])),
                const SizedBox(height: 24),
                FilledButton.icon(
                    onPressed: () => Navigator.pop(context, true),
                    icon: Icon(learned ? Icons.replay : Icons.check),
                    label:
                        Text(learned ? 'Mark for review' : 'Mark as learned'))
              ]))));
}
