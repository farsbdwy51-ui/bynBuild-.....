import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const brand = Color(0xFF16A085);
const darkInk = Color(0xFF17211F);
const lightBg = Color(0xFFF5F7F6);
const modelName = 'gemini-2.5-flash';

void main() => runApp(const AgentXApp());

class AgentXApp extends StatefulWidget {
  const AgentXApp({super.key});
  static final theme = ValueNotifier<ThemeMode>(ThemeMode.light);
  @override
  State<AgentXApp> createState() => _AgentXAppState();
}

class _AgentXAppState extends State<AgentXApp> {
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      AgentXApp.theme.value = p.getBool('dark') == true ? ThemeMode.dark : ThemeMode.light;
    });
  }

  ThemeData makeTheme(bool dark) {
    final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: dark ? Brightness.dark : Brightness.light);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xFF101715) : lightBg,
      fontFamily: '.SF Pro Text',
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF101715) : lightBg,
        foregroundColor: dark ? Colors.white : darkInk,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: '.SF Pro Display', fontSize: 22, fontWeight: FontWeight.w800, color: dark ? Colors.white : darkInk),
      ),
      cardTheme: CardThemeData(color: dark ? const Color(0xFF1A2421) : Colors.white, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF202B27) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        hintStyle: TextStyle(color: dark ? Colors.white54 : Colors.black45),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(19), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(19), borderSide: BorderSide(color: dark ? Colors.white10 : const Color(0xFFE6EBE8))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(19), borderSide: const BorderSide(color: brand, width: 1.5)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: AgentXApp.theme,
    builder: (_, mode, __) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AGENTX',
      themeMode: mode,
      theme: makeTheme(false),
      darkTheme: makeTheme(true),
      home: const HomePage(),
    ),
  );
}

Future<String> getApiKey() async => (await SharedPreferences.getInstance()).getString('api_key') ?? '';
Future<void> saveApiKey(String value) async => (await SharedPreferences.getInstance()).setString('api_key', value.trim());
Future<void> setDark(bool value) async {
  await (await SharedPreferences.getInstance()).setBool('dark', value);
  AgentXApp.theme.value = value ? ThemeMode.dark : ThemeMode.light;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final search = TextEditingController();
  List<Map<String, dynamic>> apps = [];
  static const platform = MethodChannel('agentx/apps');
  bool loading = true;
  String query = '';
  String? error;

  @override
  void initState() { super.initState(); loadApps(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> loadApps() async {
    try {
      final raw = await platform.invokeMethod<List<dynamic>>('getInstalledApps');
      final result = (raw ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      result.sort((a, b) => (a['appName'] as String).toLowerCase().compareTo((b['appName'] as String).toLowerCase()));
      if (mounted) setState(() { apps = result; loading = false; error = null; });
    } catch (e) { if (mounted) setState(() { loading = false; error = 'تعذر قراءة التطبيقات. تأكد من صلاحية عرض التطبيقات ثم أعد المحاولة.'; }); }
  }

  void openChat({String? name, String? packageName, String? apkPath}) => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatPage(appName: name, packageName: packageName, apkPath: apkPath)));

  Future<void> chooseApk() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['apk'], withData: false);
    if (result == null) return;
    openChat(name: result.files.single.name, apkPath: result.files.single.path);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = apps.where((a) => (a['appName'] as String).toLowerCase().contains(query.toLowerCase()) || (a['packageName'] as String).toLowerCase().contains(query.toLowerCase())).toList();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [Container(width: 37, height: 37, decoration: BoxDecoration(color: brand, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 25)), const SizedBox(width: 10), const Text('AGENTX')]),
        actions: [
          IconButton(tooltip: 'الوضع الليلي', onPressed: () => setDark(!dark), icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded)),
          IconButton(tooltip: 'مفتاح Gemini', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApiPage())), icon: const Icon(Icons.key_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(19, 8, 19, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(21, 22, 21, 20),
          decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF168F78), Color(0xFF0B6658)]), borderRadius: BorderRadius.circular(27), boxShadow: [BoxShadow(color: brand.withOpacity(.18), blurRadius: 22, offset: const Offset(0, 10))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('خلّي تطبيقك على مزاجك', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, fontFamily: '.SF Pro Display')),
            const SizedBox(height: 7),
            const Text('اختر تطبيقًا واطلب التعديل من مساعدك الذكي', textAlign: TextAlign.right, style: TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: chooseApk, icon: const Icon(Icons.file_open_rounded), label: const Text('اختيار ملف APK'), style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF08735F), padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)))),
          ]),
        ),
        const SizedBox(height: 23),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('تطبيقات هاتفك', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)), Text('${filtered.length} تطبيق', style: const TextStyle(color: Colors.grey, fontSize: 12))]),
        const SizedBox(height: 12),
        TextField(controller: search, textDirection: TextDirection.rtl, onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(hintText: 'ابحث عن تطبيق...', prefixIcon: Icon(Icons.search_rounded))),
        const SizedBox(height: 14),
        Expanded(child: loading ? const Center(child: CircularProgressIndicator(color: brand)) : error != null ? Center(child: Text(error!, textAlign: TextAlign.center)) : filtered.isEmpty ? const Center(child: Text('لا توجد تطبيقات مطابقة')) : RefreshIndicator(color: brand, onRefresh: loadApps, child: ListView.separated(itemCount: filtered.length, separatorBuilder: (_, __) => const SizedBox(height: 9), itemBuilder: (_, i) {
          final app = filtered[i];
          return Material(color: Theme.of(context).cardTheme.color, borderRadius: BorderRadius.circular(21), child: InkWell(borderRadius: BorderRadius.circular(21), onTap: () => openChat(name: app['appName'] as String, packageName: app['packageName'] as String), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [
            Container(width: 49, height: 49, padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: dark ? Colors.white10 : const Color(0xFFF0F5F2), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.android_rounded, color: brand, size: 30)),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(app['appName'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w750, fontSize: 16)), const SizedBox(height: 4), Text(app['packageName'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey))])),
            const SizedBox(width: 8), const Icon(Icons.chevron_left_rounded, color: Colors.grey),
          ]))));
        }))),
      ]))),
    );
  }
}

class ApiPage extends StatefulWidget {
  const ApiPage({super.key});
  @override
  State<ApiPage> createState() => _ApiPageState();
}
class _ApiPageState extends State<ApiPage> {
  final controller = TextEditingController();
  bool hide = true, loading = true;
  @override
  void initState() { super.initState(); getApiKey().then((v) { if (mounted) setState(() { controller.text = v; loading = false; }); }); }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('إعداد Gemini')), body: loading ? const Center(child: CircularProgressIndicator()) : Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SizedBox(height: 10), const Icon(Icons.auto_awesome_rounded, color: brand, size: 48), const SizedBox(height: 15), const Text('اربط AGENTX بـ Gemini', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)), const SizedBox(height: 9), const Text('أدخل مفتاح Google AI Studio. يتم حفظه محليًا على هاتفك.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, height: 1.5)), const SizedBox(height: 25),
    TextField(controller: controller, obscureText: hide, textDirection: TextDirection.ltr, decoration: InputDecoration(hintText: 'Gemini API key', suffixIcon: IconButton(onPressed: () => setState(() => hide = !hide), icon: Icon(hide ? Icons.visibility_rounded : Icons.visibility_off_rounded)))), const SizedBox(height: 17),
    FilledButton(onPressed: () async { await saveApiKey(controller.text); if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ المفتاح'))); Navigator.pop(context); } }, style: FilledButton.styleFrom(backgroundColor: brand, padding: const EdgeInsets.symmetric(vertical: 15)), child: const Text('حفظ المفتاح')),
  ])));
}

class ChatMessage { final String text; final bool user; ChatMessage(this.text, this.user); }
class ChatPage extends StatefulWidget {
  final String? appName, packageName, apkPath;
  const ChatPage({super.key, this.appName, this.packageName, this.apkPath});
  @override
  State<ChatPage> createState() => _ChatPageState();
}
class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final messages = <ChatMessage>[];
  bool busy = false;
  String? selectedApk;
  @override
  void dispose() { input.dispose(); scroll.dispose(); super.dispose(); }

  Future<void> send() async {
    final prompt = input.text.trim();
    if (prompt.isEmpty || busy) return;
    final key = await getApiKey();
    if (key.isEmpty) { if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const ApiPage())); return; }
    setState(() { messages.add(ChatMessage(prompt, true)); input.clear(); busy = true; });
    try {
      final target = selectedApk ?? widget.appName;
      final contextText = 'أنت AGENTX، مساعد عربي خبير في تطوير تطبيقات Android. ساعد المستخدم في تحديد التغييرات، وكتابة الكود والملفات المطلوبة وخطوات البناء. لا تقل إنك عدلت أو بنيت APK ما لم يحدث ذلك فعليًا. التطبيق المحدد: ${target ?? 'لم يتم تحديد تطبيق'}. اسم الحزمة: ${widget.packageName ?? 'غير متاح'}. مسار APK المختار إن وجد: ${widget.apkPath ?? 'لا يوجد'}. تنبيه: اختيار التطبيق المثبت لا يمنحك تلقائيًا ملفات المصدر أو صلاحية تعديل التطبيق المثبت. اطلب ملفات المشروع أو APK عند الحاجة، ووضح حدود التعديل المباشر.';
      final contents = messages.map((m) => {'role': m.user ? 'user' : 'model', 'parts': [{'text': m.text}]}).toList();
      final response = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent'), headers: {'Content-Type': 'application/json', 'x-goog-api-key': key}, body: jsonEncode({'systemInstruction': {'parts': [{'text': contextText}]}, 'contents': contents, 'generationConfig': {'temperature': 0.65, 'maxOutputTokens': 8192}})).timeout(const Duration(seconds: 90));
      if (response.statusCode < 200 || response.statusCode >= 300) { var message = 'HTTP ${response.statusCode}'; try { message = jsonDecode(utf8.decode(response.bodyBytes))['error']?['message'] ?? message; } catch (_) {} throw Exception(message); }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final parts = (data['candidates']?[0]?['content']?['parts'] as List?) ?? [];
      final answer = parts.map((p) => p['text'] ?? '').join('\n').trim();
      if (answer.isEmpty) throw Exception('لم يُرجع Gemini ردًا. تحقق من المفتاح وحاول مجددًا.');
      if (mounted) setState(() => messages.add(ChatMessage(answer, false)));
    } catch (e) { if (mounted) setState(() => messages.add(ChatMessage('تعذر الاتصال: ${e.toString().replaceFirst('Exception: ', '')}', false))); }
    finally { if (mounted) { setState(() => busy = false); WidgetsBinding.instance.addPostFrameCallback((_) { if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut); }); } }
  }

  Future<void> pickApk() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['apk'], withData: false);
    if (result != null) setState(() => selectedApk = result.files.single.name);
  }

  @override
  Widget build(BuildContext context) {
    final target = selectedApk ?? widget.appName;
    return Scaffold(appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('AGENTX'), if (target != null) Text(target, style: const TextStyle(fontSize: 11, color: Colors.grey))]), actions: [IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApiPage())), icon: const Icon(Icons.key_rounded))]), body: SafeArea(child: Column(children: [
      Expanded(child: messages.isEmpty ? Center(child: Padding(padding: const EdgeInsets.all(25), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 72, height: 72, decoration: BoxDecoration(color: brand.withOpacity(.12), borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.auto_awesome_rounded, color: brand, size: 38)), const SizedBox(height: 18), Text(target == null ? 'أهلًا بك في AGENTX' : 'جاهز للعمل على $target', textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)), const SizedBox(height: 8), const Text('اكتب التعديل الذي تريده، وسأساعدك في تنفيذه خطوة بخطوة.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, height: 1.5))]))) : ListView.builder(controller: scroll, padding: const EdgeInsets.all(15), itemCount: messages.length + (busy ? 1 : 0), itemBuilder: (_, i) { if (i == messages.length) return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator(color: brand)); final m = messages[i]; return Align(alignment: m.user ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: const EdgeInsets.symmetric(vertical: 6), padding: const EdgeInsets.all(15), constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .88), decoration: BoxDecoration(color: m.user ? brand.withOpacity(.16) : Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(19)), child: SelectableText(m.text, textDirection: TextDirection.rtl, style: const TextStyle(height: 1.55)))); })),
      Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (target != null) Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: brand.withOpacity(.12), borderRadius: BorderRadius.circular(12)), child: Row(children: [const Icon(Icons.android_rounded, color: brand), const SizedBox(width: 8), Expanded(child: Text(target, maxLines: 1, overflow: TextOverflow.ellipsis)), IconButton(onPressed: () => setState(() => selectedApk = null), icon: const Icon(Icons.close, size: 18))])),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [IconButton.filled(onPressed: busy ? null : send, style: IconButton.styleFrom(backgroundColor: brand, foregroundColor: Colors.white), icon: const Icon(Icons.arrow_upward_rounded)), IconButton(onPressed: busy ? null : pickApk, icon: const Icon(Icons.attach_file_rounded)), const SizedBox(width: 5), Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5, textDirection: TextDirection.rtl, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: 'اكتب طلب التعديل...')))]),
      ])),
    ])));
  }
}
