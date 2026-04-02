import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const String kBase = 'https://mydoctordz.pythonanywhere.com';
const Color kPrimary = Color(0xFF0066FF);
const Color kSuccess = Color(0xFF00B96B);
const Color kDanger  = Color(0xFFEF4444);
const Color kWarning = Color(0xFFF59E0B);
const Color kBg      = Color(0xFFF4F7FF);
const Color kCard    = Colors.white;
const Color kDark    = Color(0xFF0D1B3E);
const Color kMuted   = Color(0xFF7A8BB0);

const List<Map<String,String>> kWilayas = [
  {'code':'','name':'Toutes les wilayas'},
  {'code':'01','name':'01 - Adrar'},{'code':'02','name':'02 - Chlef'},
  {'code':'03','name':'03 - Laghouat'},{'code':'04','name':'04 - Oum El Bouaghi'},
  {'code':'05','name':'05 - Batna'},{'code':'06','name':'06 - Béjaïa'},
  {'code':'07','name':'07 - Biskra'},{'code':'08','name':'08 - Béchar'},
  {'code':'09','name':'09 - Blida'},{'code':'10','name':'10 - Bouira'},
  {'code':'11','name':'11 - Tamanrasset'},{'code':'12','name':'12 - Tébessa'},
  {'code':'13','name':'13 - Tlemcen'},{'code':'14','name':'14 - Tiaret'},
  {'code':'15','name':'15 - Tizi Ouzou'},{'code':'16','name':'16 - Alger'},
  {'code':'17','name':'17 - Djelfa'},{'code':'18','name':'18 - Jijel'},
  {'code':'19','name':'19 - Sétif'},{'code':'20','name':'20 - Saïda'},
  {'code':'21','name':'21 - Skikda'},{'code':'22','name':'22 - Sidi Bel Abbès'},
  {'code':'23','name':'23 - Annaba'},{'code':'24','name':'24 - Guelma'},
  {'code':'25','name':'25 - Constantine'},{'code':'26','name':'26 - Médéa'},
  {'code':'27','name':'27 - Mostaganem'},{'code':'28','name':"28 - M'Sila"},
  {'code':'29','name':'29 - Mascara'},{'code':'30','name':'30 - Ouargla'},
  {'code':'31','name':'31 - Oran'},{'code':'32','name':'32 - El Bayadh'},
  {'code':'33','name':'33 - Illizi'},{'code':'34','name':'34 - Bordj Bou Arréridj'},
  {'code':'35','name':'35 - Boumerdès'},{'code':'36','name':'36 - El Tarf'},
  {'code':'37','name':'37 - Tindouf'},{'code':'38','name':'38 - Tissemsilt'},
  {'code':'39','name':'39 - El Oued'},{'code':'40','name':'40 - Khenchela'},
  {'code':'41','name':'41 - Souk Ahras'},{'code':'42','name':'42 - Tipaza'},
  {'code':'43','name':'43 - Mila'},{'code':'44','name':"44 - Aïn Defla"},
  {'code':'45','name':"45 - Naâma"},{'code':'46','name':"46 - Aïn Témouchent"},
  {'code':'47','name':"47 - Ghardaïa"},{'code':'48','name':'48 - Relizane'},
  {'code':'49','name':'49 - Timimoun'},{'code':'50','name':'50 - Bordj Badji Mokhtar'},
  {'code':'51','name':'51 - Ouled Djellal'},{'code':'52','name':"52 - Béni Abbès"},
  {'code':'53','name':'53 - In Salah'},{'code':'54','name':'54 - In Guezzam'},
  {'code':'55','name':'55 - Touggourt'},{'code':'56','name':'56 - Djanet'},
  {'code':'57','name':"57 - El M'Ghair"},{'code':'58','name':'58 - El Meniaa'},
];

const List<String> kSpecs = [
  'Médecin Généraliste','Cardiologie','Dermatologie','Neurologie',
  'Orthopédie','Pédiatrie','Psychiatrie','Gynécologie','Ophtalmologie',
  'ORL','Radiologie','Oncologie','Urologie','Dentiste','Autre',
];

// ── MODELS ──────────────────────────────────────────────────

class AuthUser {
  final String token, role, username;
  final int userId;
  AuthUser({required this.token, required this.role, required this.username, required this.userId});
}

class Doctor {
  final int id;
  final String fullName, specialization, wilaya, commune, bio, phone, locationUrl;
  final double fee;
  final bool isAvailable;
  final int yearsExp;

  Doctor({required this.id, required this.fullName, required this.specialization,
    required this.wilaya, required this.commune, required this.bio,
    required this.fee, required this.isAvailable, required this.yearsExp,
    required this.phone, required this.locationUrl});

  factory Doctor.fromJson(Map<String,dynamic> j) => Doctor(
    id: j['id'] ?? 0,
    fullName: j['full_name'] ?? '',
    specialization: j['specialization'] ?? '',
    wilaya: j['wilaya'] ?? '',
    commune: j['commune'] ?? '',
    bio: j['bio'] ?? '',
    fee: ((j['consultation_fee'] ?? j['fee'] ?? 0) as num).toDouble(),
    isAvailable: j['is_available'] ?? true,
    yearsExp: ((j['years_of_experience'] ?? j['years_experience'] ?? 0) as num).toInt(),
    phone: j['phone_number'] ?? j['phone'] ?? '',
    locationUrl: j['location_url'] ?? j['clinic_address'] ?? '',
  );

  String get initials {
    final p = fullName.trim().split(' ');
    if (p.length >= 2) return '${p[0][0]}${p[1][0]}'.toUpperCase();
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : 'M';
  }
}

class TimeSlot {
  final int id;
  final String date, startTime, endTime;
  final bool isBooked;
  TimeSlot({required this.id, required this.date, required this.startTime,
    required this.endTime, required this.isBooked});
  factory TimeSlot.fromJson(Map<String,dynamic> j) => TimeSlot(
    id: j['id'] ?? 0,
    date: j['date'] ?? '',
    startTime: j['start_time'] ?? j['time'] ?? '',
    endTime: j['end_time'] ?? '',
    isBooked: j['is_booked'] ?? false,
  );
}

class Appointment {
  final int id;
  final String doctorName, patientName, specialization, date, time, status, reason;
  Appointment({required this.id, required this.doctorName, required this.patientName,
    required this.specialization, required this.date, required this.time,
    required this.status, required this.reason});
  factory Appointment.fromJson(Map<String,dynamic> j) => Appointment(
    id: j['id'] ?? 0,
    doctorName: j['doctor_name'] ?? j['doctor'] ?? '',
    patientName: j['patient_name'] ?? j['patient'] ?? '',
    specialization: j['specialization'] ?? '',
    date: j['date'] ?? '',
    time: j['time'] ?? j['start_time'] ?? '',
    status: j['status'] ?? 'en_attente',
    reason: j['reason'] ?? '',
  );

  Color get statusColor {
    switch (status) {
      case 'accepte': return kSuccess;
      case 'refuse': return kDanger;
      case 'termine': return kPrimary;
      case 'annule': return kMuted;
      default: return kWarning;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'accepte': return 'Accepté';
      case 'refuse': return 'Refusé';
      case 'termine': return 'Terminé';
      case 'annule': return 'Annulé';
      default: return 'En attente';
    }
  }
}

// ── API SERVICE ──────────────────────────────────────────────

class Api {
  static String? _token;
  static void setToken(String t) => _token = t;

  static Map<String,String> get _h => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Token $_token',
  };

  static Future<Map<String,dynamic>> login(String u, String p) async {
    final r = await http.post(Uri.parse('$kBase/api/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': u, 'password': p}));
    final d = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode == 200) return d;
    throw Exception(d['error'] ?? d['detail'] ?? 'Erreur de connexion');
  }

  static Future<bool> register(String username, String password, String firstName, String lastName, String email) async {
    final r = await http.post(Uri.parse('$kBase/api/register/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'role': 'patient',
      }));
    if (r.statusCode == 200 || r.statusCode == 201) return true;
    final d = jsonDecode(utf8.decode(r.bodyBytes));
    throw Exception(d.toString());
  }

  static Future<List<Doctor>> getDoctors({String? wilaya, String? spec}) async {
    String url = '$kBase/api/doctors/';
    final params = <String>[];
    if (wilaya != null && wilaya.isNotEmpty) params.add('wilaya=$wilaya');
    if (spec != null && spec.isNotEmpty) params.add('specialization=${Uri.encodeComponent(spec)}');
    if (params.isNotEmpty) url += '?${params.join('&')}';
    final r = await http.get(Uri.parse(url), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(utf8.decode(r.bodyBytes));
      return d.map((e) => Doctor.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger les médecins');
  }

  static Future<List<TimeSlot>> getSlots(int doctorId) async {
    final r = await http.get(Uri.parse('$kBase/api/slots/$doctorId/'), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(r.body);
      return d.map((e) => TimeSlot.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger les créneaux');
  }

  static Future<bool> book(int doctorId, int slotId, String reason) async {
    final r = await http.post(Uri.parse('$kBase/api/book/'),
      headers: _h,
      body: jsonEncode({'doctor_id': doctorId, 'slot_id': slotId, 'reason': reason}));
    return r.statusCode == 200 || r.statusCode == 201;
  }

  static Future<List<Appointment>> myAppointments() async {
    final r = await http.get(Uri.parse('$kBase/api/appointments/'), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(utf8.decode(r.bodyBytes));
      return d.map((e) => Appointment.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger vos rendez-vous');
  }

  static Future<List<Appointment>> doctorAppointments() async {
    final r = await http.get(Uri.parse('$kBase/api/appointments/'), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(utf8.decode(r.bodyBytes));
      return d.map((e) => Appointment.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger les rendez-vous');
  }

  static Future<bool> acceptAppt(int id) async {
    try {
      final r = await http.post(Uri.parse('$kBase/api/appointments/$id/accept/'), headers: _h);
      return r.statusCode == 200 || r.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> rejectAppt(int id) async {
    try {
      final r = await http.post(Uri.parse('$kBase/api/appointments/$id/reject/'), headers: _h);
      return r.statusCode == 200 || r.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String,dynamic>> profile() async {
    final r = await http.get(Uri.parse('$kBase/api/profile/'), headers: _h);
    if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
    throw Exception('Impossible de charger le profil');
  }
}

// ── STORAGE ──────────────────────────────────────────────────

class Store {
  static Future<void> save(AuthUser u) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('token', u.token);
    await p.setString('role', u.role);
    await p.setString('username', u.username);
    await p.setInt('userId', u.userId);
  }
  static Future<AuthUser?> load() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('token');
    if (t == null) return null;
    return AuthUser(token: t, role: p.getString('role') ?? 'patient',
      username: p.getString('username') ?? '', userId: p.getInt('userId') ?? 0);
  }
  static Future<void> clear() async => (await SharedPreferences.getInstance()).clear();
}

// ── MAIN ─────────────────────────────────────────────────────

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  final saved = await Store.load();
  if (saved != null) Api.setToken(saved.token);
  runApp(MyDoctorApp(auth: saved));
}

class MyDoctorApp extends StatelessWidget {
  final AuthUser? auth;
  const MyDoctorApp({super.key, this.auth});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Doctor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
        scaffoldBackgroundColor: kBg,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: kCard,
          foregroundColor: kDark,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(color: kDark, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
        ),
      ),
      home: auth == null
          ? const LoginPage()
          : (auth!.role == 'doctor' ? DoctorHome(auth: auth!) : PatientHome(auth: auth!)),
    );
  }
}

// ── REUSABLE WIDGETS ─────────────────────────────────────────

class _Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final Color? color;
  final IconData? icon;
  const _Btn({required this.label, this.onTap, this.loading = false, this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity, height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? kPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        onPressed: loading ? null : onTap,
        child: loading
            ? const SizedBox(width: 22, height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ]),
      ),
    );
  }
}

class _Field extends StatefulWidget {
  final String hint;
  final IconData icon;
  final bool pwd;
  final TextEditingController ctrl;
  final TextInputType kb;
  const _Field({required this.hint, required this.icon, this.pwd = false,
    required this.ctrl, this.kb = TextInputType.text});
  @override State<_Field> createState() => _FieldState();
}
class _FieldState extends State<_Field> {
  bool _show = false;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.06), blurRadius: 12, offset: const Offset(0,4))]),
      child: TextField(
        controller: widget.ctrl,
        obscureText: widget.pwd && !_show,
        keyboardType: widget.kb,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: const TextStyle(color: kMuted, fontSize: 14),
          prefixIcon: Icon(widget.icon, color: kPrimary),
          suffixIcon: widget.pwd ? IconButton(
            icon: Icon(_show ? Icons.visibility_off : Icons.visibility, color: kMuted, size: 20),
            onPressed: () => setState(() => _show = !_show)) : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          filled: true, fillColor: kCard,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}

Widget _statusBadge(Appointment a) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  decoration: BoxDecoration(color: a.statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
  child: Text(a.statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: a.statusColor)),
);

Widget _cardWidget({required Widget child, EdgeInsets? margin}) => Container(
  margin: margin ?? const EdgeInsets.only(bottom: 14),
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: kCard, borderRadius: BorderRadius.circular(18),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0,4))]),
  child: child,
);

class _Err extends StatelessWidget {
  final String msg;
  final VoidCallback onRetry;
  const _Err({required this.msg, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.wifi_off_rounded, size: 56, color: kMuted),
      const SizedBox(height: 12),
      Text(msg, style: const TextStyle(color: kMuted), textAlign: TextAlign.center),
      const SizedBox(height: 16),
      ElevatedButton.icon(onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded), label: const Text('Réessayer'),
        style: ElevatedButton.styleFrom(backgroundColor: kPrimary, foregroundColor: Colors.white)),
    ]));
  }
}

class _Empty extends StatelessWidget {
  final String msg;
  const _Empty({required this.msg});
  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.inbox_rounded, size: 64, color: kPrimary.withOpacity(0.3)),
      const SizedBox(height: 12),
      Text(msg, style: const TextStyle(color: kMuted, fontSize: 15)),
    ]));
  }
}

// ── LOGIN PAGE ────────────────────────────────────────────────

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final _u = TextEditingController();
  final _p = TextEditingController();
  bool _loading = false;
  String? _err;

  Future<void> _login() async {
    if (_u.text.trim().isEmpty || _p.text.isEmpty) {
      setState(() => _err = 'Veuillez remplir tous les champs'); return;
    }
    setState(() { _loading = true; _err = null; });
    try {
      final d = await Api.login(_u.text.trim(), _p.text);
      final auth = AuthUser(token: d['token'], role: d['role'] ?? 'patient',
        username: d['username'] ?? _u.text.trim(), userId: d['user_id'] ?? 0);
      Api.setToken(auth.token);
      await Store.save(auth);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => auth.role == 'doctor' ? DoctorHome(auth: auth) : PatientHome(auth: auth)));
    } catch (e) {
      setState(() => _err = e.toString().replaceAll('Exception: ',''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
          child: Column(children: [
            Center(child: Column(children: [
              Container(
                width: 90, height: 90,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kPrimary, Color(0xFF4D9EFF)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.4), blurRadius: 24, offset: const Offset(0,8))]),
                child: const Icon(Icons.monitor_heart, color: Colors.white, size: 48)),
              const SizedBox(height: 16),
              const Text('My Doctor',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: kDark, letterSpacing: -0.5)),
              const SizedBox(height: 4),
              const Text('Plateforme médicale — Algérie',
                style: TextStyle(color: kMuted, fontSize: 13)),
            ])),
            const SizedBox(height: 48),

            const Align(alignment: Alignment.centerLeft,
              child: Text('Connexion',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kDark))),
            const SizedBox(height: 4),
            const Align(alignment: Alignment.centerLeft,
              child: Text('Entrez vos identifiants',
                style: TextStyle(color: kMuted, fontSize: 14))),
            const SizedBox(height: 24),

            _Field(ctrl: _u, hint: "Nom d'utilisateur ou email", icon: Icons.person_outline),
            const SizedBox(height: 16),
            _Field(ctrl: _p, hint: 'Mot de passe', icon: Icons.lock_outline, pwd: true),
            const SizedBox(height: 12),

            if (_err != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kDanger.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.error_outline, color: kDanger, size: 18), const SizedBox(width: 8),
                  Expanded(child: Text(_err!, style: const TextStyle(color: kDanger, fontSize: 13))),
                ])),
            const SizedBox(height: 28),

            _Btn(label: 'Se connecter', onTap: _login, loading: _loading, icon: Icons.login_rounded),
            const SizedBox(height: 16),

            Row(children: [
              Expanded(child: Divider(color: kMuted.withOpacity(0.3))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('ou', style: TextStyle(color: kMuted.withOpacity(0.7), fontSize: 13))),
              Expanded(child: Divider(color: kMuted.withOpacity(0.3))),
            ]),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity, height: 52,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RegisterPage())),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: kPrimary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                icon: const Icon(Icons.person_add, color: kPrimary),
                label: const Text('Créer un compte',
                  style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700, fontSize: 16)))),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kPrimary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kPrimary.withOpacity(0.15))),
              child: const Row(children: [
                Icon(Icons.info_outline, color: kPrimary, size: 18), SizedBox(width: 8),
                Expanded(child: Text('Connectez-vous avec vos identifiants du site My Doctor',
                  style: TextStyle(color: kPrimary, fontSize: 13))),
              ])),
          ]),
        ),
      ),
    );
  }
}

// ── REGISTER PAGE ─────────────────────────────────────────────

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override State<RegisterPage> createState() => _RegisterPageState();
}
class _RegisterPageState extends State<RegisterPage> {
  final _user  = TextEditingController();
  final _pass  = TextEditingController();
  final _pass2 = TextEditingController();
  final _fname = TextEditingController();
  final _lname = TextEditingController();
  final _email = TextEditingController();
  bool _loading = false;
  String? _err;

  Future<void> _register() async {
    if (_user.text.trim().isEmpty || _pass.text.isEmpty || _email.text.trim().isEmpty) {
      setState(() => _err = 'Veuillez remplir tous les champs obligatoires (*)'); return;
    }
    if (_pass.text != _pass2.text) {
      setState(() => _err = 'Les mots de passe ne correspondent pas'); return;
    }
    if (_pass.text.length < 6) {
      setState(() => _err = 'Le mot de passe doit contenir au moins 6 caractères'); return;
    }
    setState(() { _loading = true; _err = null; });
    try {
      await Api.register(_user.text.trim(), _pass.text,
        _fname.text.trim(), _lname.text.trim(), _email.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Compte créé avec succès !'),
          backgroundColor: kSuccess, behavior: SnackBarBehavior.floating));
      Navigator.pop(context);
    } catch (e) {
      setState(() => _err = e.toString().replaceAll('Exception: ',''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: const Text('Créer un compte'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(children: [
          Center(child: Column(children: [
            Container(
              width: 70, height: 70,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kSuccess, Color(0xFF00D97E)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: kSuccess.withOpacity(0.3), blurRadius: 16)]),
              child: const Icon(Icons.person_add, color: Colors.white, size: 36)),
            const SizedBox(height: 12),
            const Text('Nouveau Compte',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kDark)),
            const Text('Inscription Patien(e)', style: TextStyle(color: kMuted, fontSize: 13)),
          ])),
          const SizedBox(height: 28),

          Row(children: [
            Expanded(child: _Field(ctrl: _fname, hint: 'Prénom', icon: Icons.badge_outlined)),
            const SizedBox(width: 12),
            Expanded(child: _Field(ctrl: _lname, hint: 'Nom', icon: Icons.badge_outlined)),
          ]),
          const SizedBox(height: 12),
          _Field(ctrl: _user, hint: "Nom d'utilisateur *", icon: Icons.person_outline),
          const SizedBox(height: 12),
          _Field(ctrl: _email, hint: 'Email *', icon: Icons.email_outlined, kb: TextInputType.emailAddress),
          const SizedBox(height: 12),
          _Field(ctrl: _pass, hint: 'Mot de passe * (min. 6 car.)', icon: Icons.lock_outline, pwd: true),
          const SizedBox(height: 12),
          _Field(ctrl: _pass2, hint: 'Confirmer le mot de passe *', icon: Icons.lock_outline, pwd: true),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kSuccess.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kSuccess.withOpacity(0.2))),
            child: const Row(children: [
              Icon(Icons.info_outline, color: kSuccess, size: 18), SizedBox(width: 8),
              Expanded(child: Text('Inscription disponible pour les patients uniquement.',
                style: TextStyle(color: kSuccess, fontSize: 12))),
            ])),
          const SizedBox(height: 16),

          if (_err != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kDanger.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.error_outline, color: kDanger, size: 18), const SizedBox(width: 8),
                Expanded(child: Text(_err!, style: const TextStyle(color: kDanger, fontSize: 13))),
              ])),
          const SizedBox(height: 20),

          _Btn(label: "Créer mon compte", onTap: _register, loading: _loading,
            color: kSuccess, icon: Icons.person_add),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Déjà un compte ? Se connecter',
              style: TextStyle(color: kPrimary, fontWeight: FontWeight.w600))),
        ]),
      ),
    );
  }
}

// ── PATIENT HOME ──────────────────────────────────────────────

class PatientHome extends StatefulWidget {
  final AuthUser auth;
  const PatientHome({super.key, required this.auth});
  @override State<PatientHome> createState() => _PatientHomeState();
}
class _PatientHomeState extends State<PatientHome> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      DoctorsPage(auth: widget.auth),
      PatientAppointmentsPage(auth: widget.auth),
      ProfilePage(auth: widget.auth),
    ];
    return Scaffold(
      body: pages[_tab],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: kCard,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 20, offset: const Offset(0,-4))]),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          backgroundColor: Colors.transparent, elevation: 0,
          selectedItemColor: kPrimary, unselectedItemColor: kMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.search_rounded), label: 'Médecins'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: 'Mes RDV'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
          ]),
      ),
    );
  }
}

// ── DOCTORS PAGE ──────────────────────────────────────────────

class DoctorsPage extends StatefulWidget {
  final AuthUser auth;
  const DoctorsPage({super.key, required this.auth});
  @override State<DoctorsPage> createState() => _DoctorsPageState();
}
class _DoctorsPageState extends State<DoctorsPage> {
  List<Doctor> _all = [], _filtered = [];
  bool _loading = true;
  String? _err, _wilaya, _spec;
  String _q = '';

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final d = await Api.getDoctors(wilaya: _wilaya, spec: _spec);
      setState(() { _all = d; _filter(); });
    } catch (e) {
      setState(() => _err = e.toString().replaceAll('Exception: ',''));
    } finally {
      setState(() => _loading = false);
    }
  }

  void _filter() {
    _filtered = _all.where((d) =>
      d.fullName.toLowerCase().contains(_q.toLowerCase()) ||
      d.specialization.toLowerCase().contains(_q.toLowerCase()) ||
      d.wilaya.toLowerCase().contains(_q.toLowerCase())
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(child: Column(children: [
        Container(
          color: kCard,
          padding: const EdgeInsets.fromLTRB(20,20,20,16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Bonjour, ${widget.auth.username} 👋',
                  style: const TextStyle(fontSize: 13, color: kMuted)),
                const Text('Trouvez votre médecin',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kDark)),
              ]),
              CircleAvatar(backgroundColor: kPrimary.withOpacity(0.12),
                child: const Icon(Icons.monitor_heart, color: kPrimary)),
            ]),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kPrimary.withOpacity(0.15))),
              child: TextField(
                onChanged: (v) { _q = v; setState(_filter); },
                decoration: const InputDecoration(
                  hintText: 'Chercher un médecin...',
                  hintStyle: TextStyle(color: kMuted, fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: kPrimary),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14))),
            ),
          ])),

        Container(
          color: kCard,
          padding: const EdgeInsets.fromLTRB(16,0,16,14),
          child: Row(children: [
            Expanded(child: _DropDown(
              hint: 'Wilaya', value: _wilaya,
              items: kWilayas.map((w) => DropdownMenuItem(
                value: w['code'],
                child: Text(w['name']!, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (v) { _wilaya = (v?.isEmpty == true) ? null : v; _load(); },
            )),
            const SizedBox(width: 10),
            Expanded(child: _DropDown(
              hint: 'Spécialité', value: _spec,
              items: kSpecs.map((s) => DropdownMenuItem(
                value: s,
                child: Text(s, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (v) { _spec = v; _load(); },
            )),
            if (_wilaya != null || _spec != null)
              IconButton(icon: const Icon(Icons.clear_rounded, color: kDanger),
                onPressed: () { _wilaya = null; _spec = null; _load(); }),
          ])),

        SizedBox(height: 48, child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          scrollDirection: Axis.horizontal,
          itemCount: kSpecs.length,
          itemBuilder: (_, i) {
            final s = kSpecs[i];
            final sel = _spec == s;
            return GestureDetector(
              onTap: () { setState(() => _spec = sel ? null : s); _load(); },
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: sel ? kPrimary : kCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sel ? kPrimary : kPrimary.withOpacity(0.3))),
                child: Text(s, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                  color: sel ? Colors.white : kPrimary))));
          })),

        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _err != null ? _Err(msg: _err!, onRetry: _load)
          : _filtered.isEmpty ? const _Empty(msg: 'Aucun médecin trouvé')
          : RefreshIndicator(
              onRefresh: _load, color: kPrimary,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (_, i) => _DoctorCard(
                  doctor: _filtered[i],
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DoctorDetailPage(doctor: _filtered[i], auth: widget.auth))))))),
      ])),
    );
  }
}

class _DropDown extends StatelessWidget {
  final String hint;
  final List<DropdownMenuItem<String>> items;
  final String? value;
  final ValueChanged<String?> onChanged;
  const _DropDown({required this.hint, required this.items, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kPrimary.withOpacity(0.2))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value, hint: Text(hint, style: const TextStyle(fontSize: 12, color: kMuted)),
          isExpanded: true, icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: kMuted),
          style: const TextStyle(fontSize: 12, color: kDark),
          items: items, onChanged: onChanged)),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final Doctor doctor;
  final VoidCallback onTap;
  const _DoctorCard({required this.doctor, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: _cardWidget(child: Row(children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [kPrimary.withOpacity(0.15), kSuccess.withOpacity(0.15)]),
            borderRadius: BorderRadius.circular(16)),
          child: Center(child: Text(doctor.initials,
            style: const TextStyle(color: kPrimary, fontSize: 22, fontWeight: FontWeight.w700)))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Dr. ${doctor.fullName}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark)),
          const SizedBox(height: 4),
          Text(doctor.specialization,
            style: const TextStyle(color: kPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.location_on, size: 13, color: kMuted), const SizedBox(width: 3),
            Expanded(child: Text('${doctor.commune}, ${doctor.wilaya}',
              style: const TextStyle(color: kMuted, fontSize: 12), overflow: TextOverflow.ellipsis)),
          ]),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: doctor.isAvailable ? kSuccess.withOpacity(0.12) : kDanger.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8)),
            child: Text(doctor.isAvailable ? 'Disponible' : 'Occupé',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                color: doctor.isAvailable ? kSuccess : kDanger))),
          const SizedBox(height: 6),
          Text('${doctor.fee.toInt()} DA',
            style: const TextStyle(fontWeight: FontWeight.w700, color: kDark, fontSize: 14)),
        ]),
      ])));
  }
}

// ── DOCTOR DETAIL PAGE ────────────────────────────────────────

class DoctorDetailPage extends StatefulWidget {
  final Doctor doctor;
  final AuthUser auth;
  const DoctorDetailPage({super.key, required this.doctor, required this.auth});
  @override State<DoctorDetailPage> createState() => _DoctorDetailPageState();
}
class _DoctorDetailPageState extends State<DoctorDetailPage> {
  List<TimeSlot> _slots = [];
  bool _loading = true;
  String? _err;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final s = await Api.getSlots(widget.doctor.id);
      setState(() => _slots = s);
    } catch (e) {
      setState(() => _err = e.toString().replaceAll('Exception: ',''));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doctor;
    return Scaffold(
      backgroundColor: kBg,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 230, pinned: true, backgroundColor: kCard,
          leading: IconButton(
            icon: Container(padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: kCard.withOpacity(0.9), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: kDark)),
            onPressed: () => Navigator.pop(context)),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [kPrimary, Color(0xFF4D9EFF)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const SizedBox(height: 40),
                Container(
                  width: 90, height: 90,
                  decoration: BoxDecoration(color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 16)]),
                  child: Center(child: Text(d.initials,
                    style: const TextStyle(color: kPrimary, fontSize: 32, fontWeight: FontWeight.w800)))),
                const SizedBox(height: 12),
                Text('Dr. ${d.fullName}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
                Text(d.specialization,
                  style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 14)),
              ]),
            ),
          ),
        ),

        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 10, runSpacing: 8, children: [
              _Chip(icon: Icons.location_on, text: '${d.commune}, ${d.wilaya}'),
              _Chip(icon: Icons.payments, text: '${d.fee.toInt()} DA'),
              if (d.yearsExp > 0) _Chip(icon: Icons.work, text: '${d.yearsExp} ans exp.'),
              _Chip(icon: d.isAvailable ? Icons.check_circle : Icons.cancel,
                text: d.isAvailable ? 'Disponible' : 'Occupé',
                color: d.isAvailable ? kSuccess : kDanger),
            ]),
            const SizedBox(height: 12),

            Row(children: [
              if (d.phone.isNotEmpty)
                Expanded(child: ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse('tel:${d.phone}');
                    if (await canLaunchUrl(uri)) launchUrl(uri);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kSuccess,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  icon: const Icon(Icons.phone, size: 18),
                  label: const Text('Appeler'))),
              if (d.phone.isNotEmpty && d.locationUrl.isNotEmpty)
                const SizedBox(width: 10),
              if (d.locationUrl.isNotEmpty)
                Expanded(child: ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(d.locationUrl);
                    if (await canLaunchUrl(uri)) launchUrl(uri);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  icon: const Icon(Icons.map, size: 18),
                  label: const Text('Localiser'))),
            ]),
            const SizedBox(height: 20),

            if (d.bio.isNotEmpty) ...[
              const Text('À propos',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kDark)),
              const SizedBox(height: 8),
              Text(d.bio, style: const TextStyle(color: kMuted, fontSize: 14, height: 1.6)),
              const SizedBox(height: 20),
            ],

            const Text('Créneaux disponibles',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kDark)),
            const SizedBox(height: 12),

            if (_loading) const Center(child: CircularProgressIndicator(color: kPrimary))
            else if (_err != null) _Err(msg: _err!, onRetry: _load)
            else if (_slots.isEmpty) const _Empty(msg: 'Aucun créneau disponible')
            else GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, childAspectRatio: 2.4, crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: _slots.length,
              itemBuilder: (_, i) {
                final s = _slots[i];
                return GestureDetector(
                  onTap: s.isBooked ? null : () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => BookPage(doctor: d, slot: s, auth: widget.auth)))
                    .then((_) => _load()),
                  child: Container(
                    decoration: BoxDecoration(
                      color: s.isBooked ? Colors.grey.withOpacity(0.08) : kPrimary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: s.isBooked ? Colors.grey.withOpacity(0.3) : kPrimary.withOpacity(0.3))),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(s.date, style: TextStyle(fontSize: 11,
                        color: s.isBooked ? kMuted : kPrimary, fontWeight: FontWeight.w600)),
                      Text('${s.startTime} - ${s.endTime}', style: TextStyle(fontSize: 12,
                        color: s.isBooked ? kMuted : kDark, fontWeight: FontWeight.w700)),
                      if (s.isBooked) const Text('Réservé',
                        style: TextStyle(fontSize: 10, color: kDanger)),
                    ])));
              }),
            const SizedBox(height: 30),
          ]),
        )),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const _Chip({required this.icon, required this.text, this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: (color ?? kPrimary).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color ?? kPrimary), const SizedBox(width: 5),
        Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: color ?? kDark)),
      ]));
  }
}

// ── BOOK PAGE ─────────────────────────────────────────────────

class BookPage extends StatefulWidget {
  final Doctor doctor;
  final TimeSlot slot;
  final AuthUser auth;
  const BookPage({super.key, required this.doctor, required this.slot, required this.auth});
  @override State<BookPage> createState() => _BookPageState();
}
class _BookPageState extends State<BookPage> {
  final _reason = TextEditingController();
  bool _loading = false;

  Future<void> _book() async {
    if (_reason.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez indiquer le motif'), backgroundColor: kWarning));
      return;
    }
    setState(() => _loading = true);
    try {
      final ok = await Api.book(widget.doctor.id, widget.slot.id, _reason.text.trim());
      if (!mounted) return;
      if (ok) {
        showDialog(context: context, barrierDismissible: false, builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle, color: kSuccess, size: 60),
            const SizedBox(height: 12),
            const Text('Rendez-vous réservé !',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Votre demande est en attente de confirmation du Dr. ${widget.doctor.fullName}.',
              textAlign: TextAlign.center, style: const TextStyle(color: kMuted)),
          ]),
          actions: [ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kSuccess),
            onPressed: () { Navigator.pop(context); Navigator.pop(context); },
            child: const Text('OK'))],
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de la réservation'), backgroundColor: kDanger));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: kDanger));
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(title: const Text('Réserver un Rendez-vous')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          _cardWidget(child: Column(children: [
            Row(children: [
              Container(width: 50, height: 50,
                decoration: BoxDecoration(color: kPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14)),
                child: Center(child: Text(widget.doctor.initials,
                  style: const TextStyle(color: kPrimary, fontSize: 18, fontWeight: FontWeight.w700)))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Dr. ${widget.doctor.fullName}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark)),
                Text(widget.doctor.specialization,
                  style: const TextStyle(color: kPrimary, fontSize: 13)),
              ])),
            ]),
            const Divider(height: 20),
            Row(children: [
              const Icon(Icons.calendar_today, size: 16, color: kPrimary), const SizedBox(width: 8),
              Text(widget.slot.date, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 16),
              const Icon(Icons.access_time, size: 16, color: kPrimary), const SizedBox(width: 8),
              Text('${widget.slot.startTime} - ${widget.slot.endTime}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
            if (widget.doctor.fee > 0) ...[
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.payments, size: 16, color: kSuccess), const SizedBox(width: 8),
                Text('${widget.doctor.fee.toInt()} DA',
                  style: const TextStyle(color: kSuccess, fontWeight: FontWeight.w600)),
              ]),
            ],
          ])),

          const SizedBox(height: 20),
          const Align(alignment: Alignment.centerLeft,
            child: Text('Motif de consultation *',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark))),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.06), blurRadius: 12)]),
            child: TextField(
              controller: _reason,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Décrivez vos symptômes...',
                hintStyle: TextStyle(color: kMuted),
                border: OutlineInputBorder(borderSide: BorderSide.none),
                filled: true, fillColor: Colors.transparent,
                contentPadding: EdgeInsets.all(16)))),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kWarning.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: const Row(children: [
              Icon(Icons.info_outline, color: kWarning, size: 18), SizedBox(width: 8),
              Expanded(child: Text("Votre RDV sera confirmé par le médecin.",
                style: TextStyle(fontSize: 12, color: kDark))),
            ])),
          const SizedBox(height: 24),
          _Btn(label: 'Confirmer la Réservation', onTap: _book, loading: _loading, icon: Icons.check_circle),
        ]),
      ),
    );
  }
}

// ── PATIENT APPOINTMENTS PAGE ─────────────────────────────────

class PatientAppointmentsPage extends StatefulWidget {
  final AuthUser auth;
  const PatientAppointmentsPage({super.key, required this.auth});
  @override State<PatientAppointmentsPage> createState() => _PatientAppointmentsPageState();
}
class _PatientAppointmentsPageState extends State<PatientAppointmentsPage> {
  List<Appointment> _list = [];
  bool _loading = true;
  String? _err;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final d = await Api.myAppointments();
      setState(() => _list = d);
    } catch (e) {
      setState(() => _err = e.toString().replaceAll('Exception: ',''));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(title: const Text('Mes Rendez-vous'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)]),
      body: _loading ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _err != null ? _Err(msg: _err!, onRetry: _load)
          : _list.isEmpty ? const _Empty(msg: 'Aucun rendez-vous pour le moment')
          : RefreshIndicator(onRefresh: _load, color: kPrimary,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _list.length,
                itemBuilder: (_, i) {
                  final a = _list[i];
                  return _cardWidget(child: Row(children: [
                    Container(width: 52, height: 52,
                      decoration: BoxDecoration(color: kPrimary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.calendar_today_rounded, color: kPrimary, size: 24)),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Dr. ${a.doctorName}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark)),
                      Text(a.specialization, style: const TextStyle(color: kPrimary, fontSize: 13)),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.access_time, size: 13, color: kMuted), const SizedBox(width: 4),
                        Text('${a.date}  ${a.time}', style: const TextStyle(color: kMuted, fontSize: 12)),
                      ]),
                    ])),
                    _statusBadge(a),
                  ]));
                })),
    );
  }
}

// ── PROFILE PAGE ──────────────────────────────────────────────

class ProfilePage extends StatefulWidget {
  final AuthUser auth;
  const ProfilePage({super.key, required this.auth});
  @override State<ProfilePage> createState() => _ProfilePageState();
}
class _ProfilePageState extends State<ProfilePage> {
  Map<String,dynamic>? _profile;
  bool _loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await Api.profile();
      if (mounted) setState(() { _profile = d; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(title: const Text('Mon Profil'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)]),
      body: _loading ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
        _cardWidget(child: Column(children: [
          Container(width: 80, height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kPrimary, Color(0xFF4D9EFF)]),
              borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.person, color: Colors.white, size: 40)),
          const SizedBox(height: 12),
          Text(widget.auth.username,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kDark)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: kSuccess.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Text(widget.auth.role == 'doctor' ? 'Médecin' : 'Patient',
              style: const TextStyle(color: kSuccess, fontWeight: FontWeight.w600, fontSize: 13))),
          if (_profile != null) ...[
            const SizedBox(height: 12),
            if (_profile!['email'] != null)
              _InfoRow(Icons.email, _profile!['email'].toString()),
            if (_profile!['specialization'] != null)
              _InfoRow(Icons.medical_services, _profile!['specialization'].toString()),
            if (_profile!['wilaya'] != null)
              _InfoRow(Icons.location_on, _profile!['wilaya'].toString()),
          ],
        ])),

        const SizedBox(height: 10),
        _MenuItem(icon: Icons.notifications_outlined, label: 'Notifications', onTap: () {}),
        _MenuItem(icon: Icons.language, label: 'Langue', onTap: () {}),
        _MenuItem(icon: Icons.info_outline, label: 'À propos de My Doctor', onTap: () {}),
        const SizedBox(height: 10),
        _MenuItem(icon: Icons.logout_rounded, label: 'Déconnexion', color: kDanger,
          onTap: () async {
            await Store.clear();
            if (context.mounted) Navigator.pushAndRemoveUntil(context,
              MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
          }),
      ])),
    );
  }
}

Widget _InfoRow(IconData icon, String text) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: Row(children: [
    Icon(icon, size: 16, color: kPrimary), const SizedBox(width: 8),
    Text(text, style: const TextStyle(color: kMuted, fontSize: 13)),
  ]));

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _MenuItem({required this.icon, required this.label, required this.onTap, this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
      child: ListTile(
        leading: Icon(icon, color: color ?? kPrimary, size: 22),
        title: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: color ?? kDark)),
        trailing: Icon(Icons.chevron_right_rounded, color: (color ?? kMuted).withOpacity(0.5)),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
  }
}

// ── DOCTOR HOME ───────────────────────────────────────────────

class DoctorHome extends StatefulWidget {
  final AuthUser auth;
  const DoctorHome({super.key, required this.auth});
  @override State<DoctorHome> createState() => _DoctorHomeState();
}
class _DoctorHomeState extends State<DoctorHome> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      DoctorDashboardPage(auth: widget.auth),
      DoctorAppointmentsPage(auth: widget.auth),
      ProfilePage(auth: widget.auth),
    ];
    return Scaffold(
      body: pages[_tab],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: kCard,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 20, offset: const Offset(0,-4))]),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          backgroundColor: Colors.transparent, elevation: 0,
          selectedItemColor: kSuccess, unselectedItemColor: kMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: 'Rendez-vous'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
          ]),
      ),
    );
  }
}

// ── DOCTOR DASHBOARD ──────────────────────────────────────────

class DoctorDashboardPage extends StatefulWidget {
  final AuthUser auth;
  const DoctorDashboardPage({super.key, required this.auth});
  @override State<DoctorDashboardPage> createState() => _DoctorDashboardPageState();
}
class _DoctorDashboardPageState extends State<DoctorDashboardPage> {
  List<Appointment> _list = [];
  bool _loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await Api.doctorAppointments();
      if (mounted) setState(() => _list = d);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final pending   = _list.where((a) => a.status == 'en_attente').length;
    final confirmed = _list.where((a) => a.status == 'accepte').length;
    final done      = _list.where((a) => a.status == 'termine').length;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Bonjour Dr. ${widget.auth.username}',
                style: const TextStyle(color: kMuted, fontSize: 13)),
              const Text('Tableau de bord',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kDark)),
            ]),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kSuccess, Color(0xFF00D97E)]),
                borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.monitor_heart, color: Colors.white, size: 24)),
          ]),
          const SizedBox(height: 24),

          Row(children: [
            _StatCard(label: 'Total', value: '${_list.length}', icon: Icons.calendar_today, color: kPrimary),
            const SizedBox(width: 12),
            _StatCard(label: 'En attente', value: '$pending', icon: Icons.hourglass_empty, color: kWarning),
            const SizedBox(width: 12),
            _StatCard(label: 'Acceptés', value: '$confirmed', icon: Icons.check_circle, color: kSuccess),
            const SizedBox(width: 12),
            _StatCard(label: 'Terminés', value: '$done', icon: Icons.done_all, color: kMuted),
          ]),
          const SizedBox(height: 24),

          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Demandes récentes',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kDark)),
            TextButton(onPressed: _load, child: const Text('Actualiser')),
          ]),
          const SizedBox(height: 12),

          if (_loading) const Center(child: CircularProgressIndicator(color: kSuccess))
          else if (_list.isEmpty) const _Empty(msg: 'Aucun rendez-vous')
          else ..._list.take(5).map((a) => _cardWidget(child: Row(children: [
            CircleAvatar(backgroundColor: kSuccess.withOpacity(0.12),
              child: const Icon(Icons.person, color: kSuccess)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.patientName.isNotEmpty ? a.patientName : 'Patient',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: kDark)),
              Text('${a.date}  ${a.time}',
                style: const TextStyle(color: kMuted, fontSize: 12)),
              if (a.reason.isNotEmpty)
                Text(a.reason, style: const TextStyle(color: kMuted, fontSize: 11),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
            _statusBadge(a),
          ]))),
        ]),
      )),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: kMuted, fontWeight: FontWeight.w500)),
      ])));
  }
}

// ── DOCTOR APPOINTMENTS PAGE ──────────────────────────────────

class DoctorAppointmentsPage extends StatefulWidget {
  final AuthUser auth;
  const DoctorAppointmentsPage({super.key, required this.auth});
  @override State<DoctorAppointmentsPage> createState() => _DoctorAppointmentsPageState();
}
class _DoctorAppointmentsPageState extends State<DoctorAppointmentsPage> {
  List<Appointment> _list = [];
  bool _loading = true;
  String? _err;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final d = await Api.doctorAppointments();
      if (mounted) setState(() => _list = d);
    } catch (e) {
      if (mounted) setState(() => _err = e.toString().replaceAll('Exception: ',''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _accept(Appointment a) async {
    final ok = await Api.acceptAppt(a.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '✅ Rendez-vous accepté' : '❌ Erreur lors de l\'acceptation'),
      backgroundColor: ok ? kSuccess : kDanger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));
    if (ok) _load();
  }

  Future<void> _reject(Appointment a) async {
    final ok = await Api.rejectAppt(a.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '🚫 Rendez-vous refusé' : '❌ Erreur lors du refus'),
      backgroundColor: ok ? kDanger : kWarning,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));
    if (ok) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(title: const Text('Rendez-vous'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)]),
      body: _loading ? const Center(child: CircularProgressIndicator(color: kSuccess))
          : _err != null ? _Err(msg: _err!, onRetry: _load)
          : _list.isEmpty ? const _Empty(msg: 'Aucun rendez-vous')
          : RefreshIndicator(onRefresh: _load, color: kSuccess,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _list.length,
                itemBuilder: (_, i) {
                  final a = _list[i];
                  return _cardWidget(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      CircleAvatar(
                        backgroundColor: kPrimary.withOpacity(0.12),
                        child: Text(
                          a.patientName.isNotEmpty ? a.patientName[0].toUpperCase() : 'P',
                          style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.patientName.isNotEmpty ? a.patientName : 'Patient',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark)),
                        Row(children: [
                          const Icon(Icons.access_time, size: 13, color: kMuted), const SizedBox(width: 4),
                          Text('${a.date}  ${a.time}',
                            style: const TextStyle(color: kMuted, fontSize: 12)),
                        ]),
                      ])),
                      _statusBadge(a),
                    ]),

                    if (a.reason.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(10)),
                        child: Row(children: [
                          const Icon(Icons.notes, size: 14, color: kMuted), const SizedBox(width: 6),
                          Expanded(child: Text(a.reason,
                            style: const TextStyle(color: kMuted, fontSize: 12))),
                        ])),
                    ],

                    if (a.status == 'en_attente') ...[
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: ElevatedButton.icon(
                          onPressed: () => _accept(a),
                          style: ElevatedButton.styleFrom(backgroundColor: kSuccess,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Accepter'))),
                        const SizedBox(width: 10),
                        Expanded(child: ElevatedButton.icon(
                          onPressed: () => _reject(a),
                          style: ElevatedButton.styleFrom(backgroundColor: kDanger,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          icon: const Icon(Icons.close, size: 16),
                          label: const Text('Refuser'))),
                      ]),
                    ],
                  ]));
                })),
    );
  }
}
