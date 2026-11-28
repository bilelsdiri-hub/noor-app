import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

final notifications = FlutterLocalNotificationsPlugin();
final navKey = GlobalKey<NavigatorState>();
List<Map<String, dynamic>> items = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final raw = await rootBundle.loadString('assets/content.json');
  items = List<Map<String, dynamic>>.from(jsonDecode(raw));
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
  await notifications.initialize(
    const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    onDidReceiveNotificationResponse: (r) => openItem(r.payload),
  );
  runApp(const App());
  final launch = await notifications.getNotificationAppLaunchDetails();
  if (launch?.didNotificationLaunchApp ?? false) {
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => openItem(launch!.notificationResponse?.payload));
  }
}

void openItem(String? payload) {
  final i = int.tryParse(payload ?? '');
  if (i == null || i < 0 || i >= items.length) return;
  navKey.currentState
      ?.push(MaterialPageRoute(builder: (_) => Details(items[i])));
}

/// يجدول إشعارات الأيام القادمة بمحتوى متغير.
Future<void> schedule(List<String> times) async {
  await notifications.cancelAll();
  if (times.isEmpty) return;
  final now = tz.TZDateTime.now(tz.local);
  var id = 0;
  for (var day = 0; day < 30 && id < 60; day++) {
    for (var t = 0; t < times.length && id < 60; t++) {
      final p = times[t].split(':').map(int.parse).toList();
      final when = tz.TZDateTime(
          tz.local, now.year, now.month, now.day + day, p[0], p[1]);
      if (!when.isAfter(now)) continue;
      final epochDay =
          DateTime.utc(when.year, when.month, when.day).millisecondsSinceEpoch ~/
              86400000;
      final i = (epochDay * times.length + t) % items.length;
      final item = items[i];
      await notifications.zonedSchedule(
        id++,
        item['type'],
        item['text'],
        when,
        NotificationDetails(
          android: AndroidNotificationDetails('daily', 'التذكير اليومي',
              styleInformation: BigTextStyleInformation(item['text'])),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: '$i',
      );
    }
  }
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'نور',
        navigatorKey: navKey,
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(colorSchemeSeed: Colors.teal),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<String> times = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    await notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    final prefs = await SharedPreferences.getInstance();
    setState(() => times = prefs.getStringList('times') ?? []);
    await schedule(times);
  }

  Future<void> save(List<String> value) async {
    value.sort();
    setState(() => times = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('times', value);
    await schedule(value);
  }

  Future<void> addTime() async {
    final t =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (t == null) return;
    final s =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (!times.contains(s)) await save([...times, s]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('نور')),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: addTime,
            icon: const Icon(Icons.add_alarm),
            label: const Text('أضف وقتا')),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            const ListTile(title: Text('أوقات الإشعارات')),
            for (final t in times)
              ListTile(
                leading: const Icon(Icons.notifications),
                title: Text(t),
                trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => save([...times]..remove(t))),
              ),
            const Divider(),
            for (final item in items)
              Card(
                child: ListTile(
                  title: Text(item['text'],
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(item['type']),
                  onTap: () => openItem('${items.indexOf(item)}'),
                ),
              ),
          ],
        ),
      );
}

class Details extends StatelessWidget {
  const Details(this.item, {super.key});
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(item['type'])),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SelectableText(item['text'],
                style: const TextStyle(fontSize: 24, height: 2)),
            const SizedBox(height: 12),
            Text(item['source']),
            const Divider(height: 32),
            Text(item['explain'],
                style: const TextStyle(fontSize: 18, height: 1.8)),
          ],
        ),
      );
}
