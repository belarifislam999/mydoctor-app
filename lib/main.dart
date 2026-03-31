import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
//  CONSTANTS
// ============================================================
const String kBaseUrl = 'https://mydoctordz.pythonanywhere.com/api';
const Color kPrimary   = Color(0xFF0066FF);
const Color kSuccess   = Color(0xFF00B96B);
const Color kBg        = Color(0xFFF4F7FF);
const Color kCard      = Colors.white;
const Color kDark      = Color(0xFF0D1B3E);
const Color kMuted     = Color(0xFF7A8BB0);

const List<String> kWilayas = [
  'Adrar','Chlef','Laghouat','Oum El Bouaghi','Batna','Béjaïa','Biskra',
  'Béchar','Blida','Bouira','Tamanrasset','Tébessa','Tlemcen','Tiaret',
  'Tizi Ouzou','Alger','Djelfa','Jijel','Sétif','Saïda','Skikda',
  'Sidi Bel Abbès','Annaba','Guelma','Constantine','Médéa','Mostaganem',
  'M\'Sila','Mascara','Ouargla','Oran','El Bayadh','Illizi',
  'Bordj Bou Arréridj','Boumerdès','El Tarf','Tindouf','Tissemsilt',
  'El Oued','Khenchela','Souk Ahras','Tipaza','Mila','Aïn Defla',
  'Naâma','Aïn Témouchent','Ghardaïa','Relizane',
];

const List<String> kSpecs = [
  'Généraliste','Cardiologue','Dermatologue','Gynécologue','Pédiatre',
  'Ophtalmologue','Orthopédiste','Neurologue','Psychiatre','Urologue',
  'ORL','Chirurgien','Radiologue','Gastro-entérologue','Endocrinologue',
];

// ============================================================
//  MODELS
// ============================================================
class AuthToken {
  final String token, role, username;
  final int userId;
  AuthToken({required this.token, required this.role, required this.username, this.userId = 0});
}

class Doctor {
  final int id;
  final String fullName, specialization, wilaya, commune, bio, phone;
  final double fee;
  final bool isAvailable;
  Doctor({required this.id, required this.fullName, required this.specialization,
    required this.wilaya, required this.commune, required this.bio,
    required this.fee, required this.isAvailable, this.phone = ''});
  factory Doctor.fromJson(Map<String, dynamic> j) => Doctor(
    id: j['id'], fullName: j['full_name'] ?? '',
    specialization: j['specialization'] ?? '', wilaya: j['wilaya'] ?? '',
    commune: j['commune'] ?? '', bio: j['bio'] ?? '',
    fee: (j['fee'] ?? 0).toDouble(), isAvailable: j['is_available'] ?? false,
    phone: j['phone'] ?? '',
  );
}

class TimeSlot {
  final int id;
  final String date, startTime, endTime;
  final bool isBooked;
  TimeSlot({required this.id, required this.date, required this.startTime,
    required this.endTime, required this.isBooked});
  factory TimeSlot.fromJson(Map<String, dynamic> j) => TimeSlot(
    id: j['id'], date: j['date'] ?? '',
    startTime: j['start_time'] ?? '', endTime: j['end_time'] ?? '',
    isBooked: j['is_booked'] ?? false,
  );
}

class Appointment {
  final int id;
  final String doctorName, specialization, date, time, status, reason, patientName;
  Appointment({required this.id, required this.doctorName,
    required this.specialization, required this.date, required this.time,
    required this.status, this.reason = '', this.patientName = ''});
  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
    id: j['id'],
    doctorName: j['doctor_name'] ?? j['doctor']?['full_name'] ?? '',
    specialization: j['specialization'] ?? j['doctor']?['specialization'] ?? '',
    date: j['date'] ?? '',
    time: j['time'] ?? j['start_time'] ?? '',
    status: j['status'] ?? 'pending',
    reason: j['reason'] ?? '',
    patientName: j['patient_name'] ?? j['patient_username'] ?? '',
  );
}

// ============================================================
//  API SERVICE
// ============================================================
class Api {
  static String? _token;
  static void setToken(String t) => _token = t;

  static Map<String, String> get _h => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Token $_token',
  };

  static Future<Map<String, dynamic>> login(String u, String p) async {
    final r = await http.post(Uri.parse('$kBaseUrl/login/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': u, 'password': p}));
    if (r.statusCode == 200) return jsonDecode(r.body);
    final err = jsonDecode(r.body);
    throw Exception(err['detail'] ?? err['non_field_errors']?[0] ?? 'Erreur de connexion');
  }

  static Future<List<Doctor>> getDoctors({String? wilaya, String? spec}) async {
    String url = '$kBaseUrl/doctors/';
    final p = <String>[];
    if (wilaya != null && wilaya.isNotEmpty) p.add('wilaya=${Uri.encodeComponent(wilaya)}');
    if (spec != null && spec.isNotEmpty) p.add('specialization=${Uri.encodeComponent(spec)}');
    if (p.isNotEmpty) url += '?${p.join('&')}';
    final r = await http.get(Uri.parse(url), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(utf8.decode(r.bodyBytes));
      return d.map((e) => Doctor.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger les médecins (${r.statusCode})');
  }

  // ✅ FIX: URL correcte /api/slots/<id>/
  static Future<List<TimeSlot>> getSlots(int doctorId) async {
    final r = await http.get(Uri.parse('$kBaseUrl/slots/$doctorId/'), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(r.body);
      return d.map((e) => TimeSlot.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger les créneaux (${r.statusCode})');
  }

  static Future<bool> book(int slotId) async {
    final r = await http.post(Uri.parse('$kBaseUrl/book/'),
        headers: _h, body: jsonEncode({'slot_id': slotId}));
    return r.statusCode == 200 || r.statusCode == 201;
  }

  // ✅ FIX: patient appointments
  static Future<List<Appointment>> getMyAppointments() async {
    final r = await http.get(Uri.parse('$kBaseUrl/appointments/'), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(r.body);
      return d.map((e) => Appointment.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger les rendez-vous (${r.statusCode})');
  }

  // ✅ NOUVEAU: doctor appointments
  static Future<List<Appointment>> getDoctorAppointments() async {
    final r = await http.get(Uri.parse('$kBaseUrl/doctor/appointments/'), headers: _h);
    if (r.statusCode == 200) {
      final List d = jsonDecode(r.body);
      return d.map((e) => Appointment.fromJson(e)).toList();
    }
    throw Exception('Impossible de charger (${r.statusCode})');
  }

  static Future<bool> acceptAppointment(int id) async {
    final r = await http.post(Uri.parse('$kBaseUrl/doctor/appointments/$id/accept/'), headers: _h);
    return r.statusCode == 200;
  }

  static Future<bool> rejectAppointment(int id) async {
    final r = await http.post(Uri.parse('$kBaseUrl/doctor/appointments/$id/reject/'), headers: _h);
    return r.statusCode == 200;
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final r = await http.get(Uri.parse('$kBaseUrl/profile/'), headers: _h);
    if (r.statusCode == 200) return jsonDecode(r.body);
    throw Exception('Profil introuvable');
  }
}

// ============================================================
//  AUTH STORAGE
// ============================================================
class AuthStorage {
  static Future<void> save(AuthToken a) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('token', a.token);
    await p.setString('role', a.role);
    await p.setString('username', a.username);
    await p.setInt('user_id', a.userId);
  }
  static Future<AuthToken?> load() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('token');
    if (t == null) return null;
    return AuthToken(token: t, role: p.getString('role') ?? 'patient',
        username: p.getString('username') ?? '', userId: p.getInt('user_id') ?? 0);
  }
  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.clear();
  }
}

// ============================================================
//  MAIN
// ============================================================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark));
  final auth = await AuthStorage.load();
  if (auth != null) Api.setToken(auth.token);
  runApp(MyDoctorApp(auth: auth));
}

class MyDoctorApp extends StatelessWidget {
  final AuthToken? auth;
  const MyDoctorApp({super.key, this.auth});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'My Doctor', debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
      scaffoldBackgroundColor: kBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white, foregroundColor: kDark, elevation: 0, centerTitle: true,
        titleTextStyle: TextStyle(color: kDark, fontSize: 18, fontWeight: FontWeight.w700)),
    ),
    home: auth == null ? const LoginPage()
        : auth!.role == 'doctor' ? DoctorHome(auth: auth!)
        : PatientHome(auth: auth!),
  );
}

// ============================================================
//  SHARED WIDGETS
// ============================================================
class _Btn extends StatelessWidget {
  final String label; final VoidCallback? onTap; final bool loading;
  final Color? color; final IconData? icon;
  const _Btn({required this.label, this.onTap, this.loading=false, this.color, this.icon});
  @override
  Widget build(BuildContext context) => SizedBox(width: double.infinity, height: 52,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: color ?? kPrimary, foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
      onPressed: loading ? null : onTap,
      child: loading ? const SizedBox(width: 22, height: 22,
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
          : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ]),
    ),
  );
}

class _Field extends StatefulWidget {
  final String hint; final IconData icon; final bool password;
  final TextEditingController ctrl; final TextInputType kb;
  const _Field({required this.hint, required this.icon, required this.ctrl,
    this.password=false, this.kb=TextInputType.text});
  @override State<_Field> createState() => _FieldState();
}
class _FieldState extends State<_Field> {
  bool _show = false;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.06), blurRadius: 12, offset: const Offset(0,4))]),
    child: TextField(controller: widget.ctrl, obscureText: widget.password && !_show, keyboardType: widget.kb,
      decoration: InputDecoration(hintText: widget.hint, hintStyle: const TextStyle(color: kMuted, fontSize: 14),
          prefixIcon: Icon(widget.icon, color: kPrimary, size: 22),
          suffixIcon: widget.password ? IconButton(
              icon: Icon(_show ? Icons.visibility_off : Icons.visibility, color: kMuted, size: 20),
              onPressed: () => setState(() => _show = !_show)) : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          filled: true, fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16))),
  );
}

Color _statusColor(String s) {
  switch (s.toLowerCase()) {
    case 'confirmed': return kSuccess;
    case 'cancelled': return Colors.red;
    default: return Colors.orange;
  }
}
String _statusLabel(String s) {
  switch (s.toLowerCase()) {
    case 'confirmed': return 'Confirmé';
    case 'cancelled': return 'Annulé';
    default: return 'En attente';
  }
}

Widget _errorBox(String msg, VoidCallback retry) => Center(child: Padding(
  padding: const EdgeInsets.all(24),
  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    const Icon(Icons.wifi_off_rounded, size: 56, color: kMuted),
    const SizedBox(height: 12),
    Text(msg, style: const TextStyle(color: kMuted), textAlign: TextAlign.center),
    const SizedBox(height: 16),
    ElevatedButton.icon(onPressed: retry, icon: const Icon(Icons.refresh_rounded),
        label: const Text('Réessayer'),
        style: ElevatedButton.styleFrom(backgroundColor: kPrimary, foregroundColor: Colors.white)),
  ]),
));

Widget _empty(String msg) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
  Icon(Icons.inbox_rounded, size: 64, color: kPrimary.withOpacity(0.3)),
  const SizedBox(height: 12),
  Text(msg, style: const TextStyle(color: kMuted, fontSize: 15)),
]));

// ============================================================
//  LOGIN PAGE
// ============================================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginState();
}
class _LoginState extends State<LoginPage> {
  final _u = TextEditingController();
  final _p = TextEditingController();
  bool _loading = false; String? _err;

  Future<void> _login() async {
    if (_u.text.trim().isEmpty || _p.text.isEmpty) {
      setState(() => _err = 'Veuillez remplir tous les champs'); return;
    }
    setState(() { _loading = true; _err = null; });
    try {
      final d = await Api.login(_u.text.trim(), _p.text);
      final auth = AuthToken(
        token: d['token'] ?? d['key'] ?? '',
        role: d['role'] ?? 'patient',
        username: d['username'] ?? _u.text.trim(),
        userId: d['user_id'] ?? 0,
      );
      Api.setToken(auth.token);
      await AuthStorage.save(auth);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => auth.role == 'doctor' ? DoctorHome(auth: auth) : PatientHome(auth: auth)));
    } catch (e) {
      setState(() => _err = e.toString().replaceAll('Exception: ', ''));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: kBg,
    body: SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Column(children: [
          Container(width: 80, height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kPrimary, Color(0xFF4D9EFF)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.35), blurRadius: 20, offset: const Offset(0,8))]),
            child: const Icon(Icons.local_hospital_rounded, color: Colors.white, size: 40)),
          const SizedBox(height: 16),
          const Text('My Doctor', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kDark, letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text('Votre santé, notre priorité', style: TextStyle(color: kMuted, fontSize: 14)),
        ])),
        const SizedBox(height: 48),
        const Text('Connexion', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kDark)),
        const SizedBox(height: 6),
        const Text('Entrez vos identifiants pour continuer', style: TextStyle(color: kMuted, fontSize: 14)),
        const SizedBox(height: 28),
        _Field(ctrl: _u, hint: 'Nom d\'utilisateur', icon: Icons.person_outline),
        const SizedBox(height: 16),
        _Field(ctrl: _p, hint: 'Mot de passe', icon: Icons.lock_outline, password: true),
        const SizedBox(height: 12),
        if (_err != null) Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 18), const SizedBox(width: 8),
            Expanded(child: Text(_err!, style: const TextStyle(color: Colors.red, fontSize: 13))),
          ]),
        ),
        const SizedBox(height: 28),
        _Btn(label: 'Se connecter', onTap: _login, loading: _loading, icon: Icons.login_rounded),
      ]),
    )),
  );
}

// ============================================================
//  PATIENT HOME
// ============================================================
class PatientHome extends StatefulWidget {
  final AuthToken auth;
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
        decoration: BoxDecoration(color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 20, offset: const Offset(0,-4))]),
        child: BottomNavigationBar(
          currentIndex: _tab, onTap: (i) => setState(() => _tab = i),
          backgroundColor: Colors.transparent, elevation: 0,
          selectedItemColor: kPrimary, unselectedItemColor: kMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.search_rounded), label: 'Médecins'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: 'Mes RDV'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  DOCTORS LIST
// ============================================================
class DoctorsPage extends StatefulWidget {
  final AuthToken auth;
  const DoctorsPage({super.key, required this.auth});
  @override State<DoctorsPage> createState() => _DoctorsPageState();
}
class _DoctorsPageState extends State<DoctorsPage> {
  List<Doctor> _all = [], _shown = [];
  bool _loading = true; String? _err, _wilaya, _spec; String _q = '';

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final d = await Api.getDoctors(wilaya: _wilaya, spec: _spec);
      setState(() { _all = d; _filter(); });
    } catch (e) { setState(() => _err = e.toString().replaceAll('Exception: ','')); }
    finally { setState(() => _loading = false); }
  }

  void _filter() {
    _shown = _all.where((d) =>
        d.fullName.toLowerCase().contains(_q.toLowerCase()) ||
        d.specialization.toLowerCase().contains(_q.toLowerCase()) ||
        d.wilaya.toLowerCase().contains(_q.toLowerCase())).toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: kBg,
    body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(20,20,20,16), color: Colors.white,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Bonjour, ${widget.auth.username} 👋', style: const TextStyle(fontSize: 13, color: kMuted)),
              const Text('Trouvez votre médecin', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kDark)),
            ]),
            CircleAvatar(backgroundColor: kPrimary.withOpacity(0.12),
                child: const Icon(Icons.notifications_none_rounded, color: kPrimary)),
          ]),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kPrimary.withOpacity(0.15))),
            child: TextField(onChanged: (v) => setState(() { _q = v; _filter(); }),
              decoration: const InputDecoration(hintText: 'Rechercher un médecin...',
                  hintStyle: TextStyle(color: kMuted, fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: kPrimary),
                  border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: 14))),
          ),
        ]),
      ),
      Container(color: Colors.white, padding: const EdgeInsets.fromLTRB(16,0,16,14),
        child: Row(children: [
          Expanded(child: _Drop(hint: 'Wilaya', items: kWilayas, value: _wilaya,
              onChanged: (v) { setState(() => _wilaya = v); _load(); })),
          const SizedBox(width: 10),
          Expanded(child: _Drop(hint: 'Spécialité', items: kSpecs, value: _spec,
              onChanged: (v) { setState(() => _spec = v); _load(); })),
          if (_wilaya != null || _spec != null)
            IconButton(icon: const Icon(Icons.clear_rounded, color: Colors.red),
                onPressed: () { setState(() { _wilaya = null; _spec = null; }); _load(); }),
        ]),
      ),
      SizedBox(height: 48, child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal, itemCount: kSpecs.length,
        itemBuilder: (_, i) {
          final s = kSpecs[i]; final sel = _spec == s;
          return GestureDetector(
            onTap: () { setState(() => _spec = sel ? null : s); _load(); },
            child: Container(margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: sel ? kPrimary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sel ? kPrimary : kPrimary.withOpacity(0.3))),
              child: Text(s, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                  color: sel ? Colors.white : kPrimary))));
        },
      )),
      const Divider(height: 1),
      Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _err != null ? _errorBox(_err!, _load)
          : _shown.isEmpty ? _empty('Aucun médecin trouvé')
          : RefreshIndicator(onRefresh: _load, color: kPrimary,
            child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: _shown.length,
              itemBuilder: (_, i) => _DoctorCard(doctor: _shown[i],
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => DoctorDetailPage(doctor: _shown[i]))))))),
    ])),
  );
}

class _Drop extends StatelessWidget {
  final String hint; final List<String> items; final String? value;
  final ValueChanged<String?> onChanged;
  const _Drop({required this.hint, required this.items, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Container(height: 38, padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kPrimary.withOpacity(0.2))),
    child: DropdownButtonHideUnderline(child: DropdownButton<String>(
      value: value, hint: Text(hint, style: const TextStyle(fontSize: 12, color: kMuted)),
      isExpanded: true, icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: kMuted),
      style: const TextStyle(fontSize: 12, color: kDark),
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: onChanged)));
}

class _DoctorCard extends StatelessWidget {
  final Doctor doctor; final VoidCallback onTap;
  const _DoctorCard({required this.doctor, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap,
    child: Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.07), blurRadius: 16, offset: const Offset(0,6))]),
      child: Row(children: [
        Container(width: 64, height: 64,
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: [kPrimary.withOpacity(0.15), kSuccess.withOpacity(0.15)]),
              borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.person, color: kPrimary, size: 32)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Dr. ${doctor.fullName}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark)),
          const SizedBox(height: 4),
          Text(doctor.specialization, style: const TextStyle(color: kPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.location_on, size: 13, color: kMuted), const SizedBox(width: 3),
            Flexible(child: Text('${doctor.commune}, ${doctor.wilaya}',
                style: const TextStyle(color: kMuted, fontSize: 12), overflow: TextOverflow.ellipsis)),
          ]),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: doctor.isAvailable ? kSuccess.withOpacity(0.12) : Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8)),
            child: Text(doctor.isAvailable ? 'Disponible' : 'Occupé',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                    color: doctor.isAvailable ? kSuccess : Colors.red))),
          const SizedBox(height: 8),
          Text('${doctor.fee.toInt()} DA', style: const TextStyle(fontWeight: FontWeight.w700, color: kDark, fontSize: 14)),
        ]),
      ]),
    ),
  );
}

// ============================================================
//  DOCTOR DETAIL + SLOTS ✅ FIXED - grouped by date
// ============================================================
class DoctorDetailPage extends StatefulWidget {
  final Doctor doctor;
  const DoctorDetailPage({super.key, required this.doctor});
  @override State<DoctorDetailPage> createState() => _DoctorDetailState();
}
class _DoctorDetailState extends State<DoctorDetailPage> {
  List<TimeSlot> _slots = [];
  Map<String, List<TimeSlot>> _grouped = {};
  bool _loading = true; String? _err;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final slots = await Api.getSlots(widget.doctor.id);
      final Map<String, List<TimeSlot>> grouped = {};
      for (final s in slots) { grouped.putIfAbsent(s.date, () => []).add(s); }
      setState(() { _slots = slots; _grouped = grouped; });
    } catch (e) { setState(() => _err = e.toString().replaceAll('Exception: ','')); }
    finally { setState(() => _loading = false); }
  }

  Future<void> _book(TimeSlot slot) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Confirmer le RDV', style: TextStyle(fontWeight: FontWeight.w700)),
      content: Text('Rendez-vous le ${slot.date}\nde ${slot.startTime} à ${slot.endTime}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: kPrimary, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          onPressed: () => Navigator.pop(context, true), child: const Text('Confirmer')),
      ],
    ));
    if (ok != true) return;
    try {
      final res = await Api.book(slot.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res ? '✅ Rendez-vous confirmé !' : '❌ Erreur lors de la réservation'),
        backgroundColor: res ? kSuccess : Colors.red, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));
      if (res) _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doctor;
    return Scaffold(backgroundColor: kBg,
      body: CustomScrollView(slivers: [
        SliverAppBar(expandedHeight: 220, pinned: true, backgroundColor: Colors.white,
          leading: IconButton(
            icon: Container(padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: kDark)),
            onPressed: () => Navigator.pop(context)),
          flexibleSpace: FlexibleSpaceBar(background: Container(
            decoration: const BoxDecoration(gradient: LinearGradient(
                colors: [kPrimary, Color(0xFF4D9EFF)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const SizedBox(height: 40),
              Container(width: 90, height: 90,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 16)]),
                child: const Icon(Icons.person, color: kPrimary, size: 48)),
              const SizedBox(height: 12),
              Text('Dr. ${d.fullName}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
              Text(d.specialization, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 14)),
            ]),
          )),
        ),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _Chip(icon: Icons.location_on, label: '${d.commune}, ${d.wilaya}'),
              const SizedBox(width: 8),
              _Chip(icon: Icons.attach_money, label: '${d.fee.toInt()} DA'),
              const SizedBox(width: 8),
              _Chip(icon: Icons.circle, label: d.isAvailable ? 'Disponible' : 'Occupé',
                  color: d.isAvailable ? kSuccess : Colors.red),
            ]),
            if (d.phone.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.phone, size: 16, color: kPrimary), const SizedBox(width: 8),
                Text(d.phone, style: const TextStyle(color: kDark, fontSize: 14, fontWeight: FontWeight.w500)),
              ]),
            ],
            if (d.bio.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('À propos', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kDark)),
              const SizedBox(height: 8),
              Text(d.bio, style: const TextStyle(color: kMuted, fontSize: 14, height: 1.6)),
            ],
            const SizedBox(height: 20),
            // ✅ Créneaux groupés par date — comme le site web
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Créneaux disponibles', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kDark)),
              Text('${_slots.where((s) => !s.isBooked).length} libre(s)',
                  style: const TextStyle(color: kSuccess, fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 12),
            if (_loading) const Center(child: CircularProgressIndicator(color: kPrimary))
            else if (_err != null) _errorBox(_err!, _load)
            else if (_slots.isEmpty) _empty('Aucun créneau disponible')
            else ..._grouped.entries.map((entry) => Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(margin: const EdgeInsets.only(top: 16, bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: kPrimary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kPrimary.withOpacity(0.2))),
                  child: Row(children: [
                    const Icon(Icons.calendar_today, size: 15, color: kPrimary), const SizedBox(width: 8),
                    Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700, color: kPrimary, fontSize: 14)),
                  ])),
                GridView.builder(
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, childAspectRatio: 2.1, crossAxisSpacing: 8, mainAxisSpacing: 8),
                  itemCount: entry.value.length,
                  itemBuilder: (_, i) {
                    final s = entry.value[i];
                    return GestureDetector(
                      onTap: s.isBooked ? null : () => _book(s),
                      child: Container(
                        decoration: BoxDecoration(
                          color: s.isBooked ? Colors.grey.withOpacity(0.08) : kSuccess.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: s.isBooked ? Colors.grey.withOpacity(0.3) : kSuccess.withOpacity(0.5))),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(s.startTime, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                              color: s.isBooked ? kMuted : kDark)),
                          Text(s.endTime, style: TextStyle(fontSize: 10, color: s.isBooked ? kMuted : kMuted)),
                          Text(s.isBooked ? 'Réservé' : 'Réserver',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700,
                                  color: s.isBooked ? Colors.red : kSuccess)),
                        ]),
                      ),
                    );
                  }),
              ])),
            const SizedBox(height: 30),
          ],
        ))),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon; final String label; final Color? color;
  const _Chip({required this.icon, required this.label, this.color});
  @override
  Widget build(BuildContext context) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)]),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 14, color: color ?? kPrimary), const SizedBox(width: 4),
      Flexible(child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
          color: color ?? kDark), overflow: TextOverflow.ellipsis)),
    ])));
}

// ============================================================
//  PATIENT APPOINTMENTS
// ============================================================
class PatientAppointmentsPage extends StatefulWidget {
  final AuthToken auth;
  const PatientAppointmentsPage({super.key, required this.auth});
  @override State<PatientAppointmentsPage> createState() => _PatApptState();
}
class _PatApptState extends State<PatientAppointmentsPage> {
  List<Appointment> _list = []; bool _loading = true; String? _err;
  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try { setState(() => _list = []); final d = await Api.getMyAppointments(); setState(() => _list = d); }
    catch (e) { setState(() => _err = e.toString().replaceAll('Exception: ','')); }
    finally { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: kBg,
    appBar: AppBar(title: const Text('Mes Rendez-vous'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)]),
    body: _loading ? const Center(child: CircularProgressIndicator(color: kPrimary))
        : _err != null ? _errorBox(_err!, _load)
        : _list.isEmpty ? _empty('Aucun rendez-vous pour le moment')
        : RefreshIndicator(onRefresh: _load, color: kPrimary,
          child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: _list.length,
            itemBuilder: (_, i) => _PatApptCard(appt: _list[i]))),
  );
}
class _PatApptCard extends StatelessWidget {
  final Appointment appt;
  const _PatApptCard({required this.appt});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0,4))]),
    child: Row(children: [
      Container(width: 52, height: 52,
        decoration: BoxDecoration(color: kPrimary.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.calendar_today_rounded, color: kPrimary, size: 24)),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Dr. ${appt.doctorName}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark)),
        Text(appt.specialization, style: const TextStyle(color: kPrimary, fontSize: 13)),
        const SizedBox(height: 4),
        Row(children: [
          const Icon(Icons.access_time, size: 13, color: kMuted), const SizedBox(width: 4),
          Text('${appt.date}  ${appt.time}', style: const TextStyle(color: kMuted, fontSize: 12)),
        ]),
      ])),
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: _statusColor(appt.status).withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(_statusLabel(appt.status),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _statusColor(appt.status)))),
    ]),
  );
}

// ============================================================
//  DOCTOR HOME
// ============================================================
class DoctorHome extends StatefulWidget {
  final AuthToken auth;
  const DoctorHome({super.key, required this.auth});
  @override State<DoctorHome> createState() => _DoctorHomeState();
}
class _DoctorHomeState extends State<DoctorHome> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      DoctorDashboard(auth: widget.auth),
      DoctorAppointmentsPage(auth: widget.auth),
      ProfilePage(auth: widget.auth),
    ];
    return Scaffold(
      body: pages[_tab],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 20, offset: const Offset(0,-4))]),
        child: BottomNavigationBar(
          currentIndex: _tab, onTap: (i) => setState(() => _tab = i),
          backgroundColor: Colors.transparent, elevation: 0,
          selectedItemColor: kSuccess, unselectedItemColor: kMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: 'Rendez-vous'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}

class DoctorDashboard extends StatefulWidget {
  final AuthToken auth;
  const DoctorDashboard({super.key, required this.auth});
  @override State<DoctorDashboard> createState() => _DoctorDashState();
}
class _DoctorDashState extends State<DoctorDashboard> {
  List<Appointment> _list = []; bool _loading = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() => _loading = true);
    try { final d = await Api.getDoctorAppointments(); setState(() => _list = d); }
    catch (_) {}
    setState(() => _loading = false);
  }
  @override
  Widget build(BuildContext context) {
    final pending = _list.where((a) => a.status == 'pending').length;
    final confirmed = _list.where((a) => a.status == 'confirmed').length;
    return Scaffold(backgroundColor: kBg,
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(20), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Bonjour Dr. ${widget.auth.username}', style: const TextStyle(color: kMuted, fontSize: 13)),
            const Text('Tableau de bord', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kDark)),
          ]),
          Container(padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [kSuccess, Color(0xFF00D97E)]),
                borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.local_hospital, color: Colors.white, size: 24)),
        ]),
        const SizedBox(height: 24),
        Row(children: [
          _StatCard(label: 'Total', value: '${_list.length}', icon: Icons.calendar_today, color: kPrimary),
          const SizedBox(width: 14),
          _StatCard(label: 'En attente', value: '$pending', icon: Icons.hourglass_empty, color: Colors.orange),
          const SizedBox(width: 14),
          _StatCard(label: 'Confirmés', value: '$confirmed', icon: Icons.check_circle, color: kSuccess),
        ]),
        const SizedBox(height: 24),
        const Text('Derniers rendez-vous', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kDark)),
        const SizedBox(height: 12),
        if (_loading) const Center(child: CircularProgressIndicator(color: kSuccess))
        else if (_list.isEmpty) _empty('Aucun rendez-vous')
        else ..._list.take(5).map((a) => _DocApptCard(appt: a)),
      ])),
    );
  }
}

// ============================================================
//  DOCTOR APPOINTMENTS ✅ avec filtres + accepter/rejeter
// ============================================================
class DoctorAppointmentsPage extends StatefulWidget {
  final AuthToken auth;
  const DoctorAppointmentsPage({super.key, required this.auth});
  @override State<DoctorAppointmentsPage> createState() => _DocApptPageState();
}
class _DocApptPageState extends State<DoctorAppointmentsPage> {
  List<Appointment> _list = []; bool _loading = true; String? _err;
  String _filter = 'all';

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try { final d = await Api.getDoctorAppointments(); setState(() => _list = d); }
    catch (e) { setState(() => _err = e.toString().replaceAll('Exception: ','')); }
    finally { setState(() => _loading = false); }
  }

  Future<void> _accept(Appointment a) async {
    final ok = await Api.acceptAppointment(a.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '✅ Rendez-vous accepté' : '❌ Erreur'),
      backgroundColor: ok ? kSuccess : Colors.red, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));
    if (ok) _load();
  }

  Future<void> _reject(Appointment a) async {
    final confirm = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Rejeter le RDV ?', style: TextStyle(fontWeight: FontWeight.w700)),
      content: Text('Rejeter le rendez-vous de "${a.patientName}" ?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          onPressed: () => Navigator.pop(context, true), child: const Text('Rejeter')),
      ],
    ));
    if (confirm != true) return;
    final ok = await Api.rejectAppointment(a.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '🚫 Rendez-vous rejeté' : '❌ Erreur'),
      backgroundColor: ok ? Colors.orange : Colors.red, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));
    if (ok) _load();
  }

  List<Appointment> get _filtered =>
      _filter == 'all' ? _list : _list.where((a) => a.status == _filter).toList();

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: kBg,
    appBar: AppBar(title: const Text('Rendez-vous patients'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)]),
    body: Column(children: [
      Container(color: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          for (final f in [('all','Tous'), ('pending','Attente'), ('confirmed','Confirmés'), ('cancelled','Annulés')])
            Expanded(child: GestureDetector(
              onTap: () => setState(() => _filter = f.$1),
              child: Container(margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _filter == f.$1 ? kPrimary : kBg, borderRadius: BorderRadius.circular(10)),
                child: Text(f.$2, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                        color: _filter == f.$1 ? Colors.white : kMuted))))),
        ]),
      ),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _err != null ? _errorBox(_err!, _load)
          : _filtered.isEmpty ? _empty('Aucun rendez-vous')
          : RefreshIndicator(onRefresh: _load, color: kPrimary,
            child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: _filtered.length,
              itemBuilder: (_, i) => _DocApptCard(
                appt: _filtered[i],
                onAccept: _filtered[i].status == 'pending' ? () => _accept(_filtered[i]) : null,
                onReject: _filtered[i].status == 'pending' ? () => _reject(_filtered[i]) : null,
              )))),
    ]),
  );
}

class _DocApptCard extends StatelessWidget {
  final Appointment appt;
  final VoidCallback? onAccept, onReject;
  const _DocApptCard({required this.appt, this.onAccept, this.onReject});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0,4))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(backgroundColor: kSuccess.withOpacity(0.12),
            child: const Icon(Icons.person, color: kSuccess)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(appt.patientName.isNotEmpty ? appt.patientName : 'Patient',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kDark)),
          Row(children: [
            const Icon(Icons.access_time, size: 13, color: kMuted), const SizedBox(width: 4),
            Text('${appt.date}  ${appt.time}', style: const TextStyle(color: kMuted, fontSize: 12)),
          ]),
        ])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: _statusColor(appt.status).withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
          child: Text(_statusLabel(appt.status),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _statusColor(appt.status)))),
      ]),
      if (appt.reason.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text('Motif: ${appt.reason}', style: const TextStyle(color: kMuted, fontSize: 13)),
      ],
      // ✅ Boutons accepter / rejeter pour les rendez-vous en attente
      if (onAccept != null || onReject != null) ...[
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: onReject,
            icon: const Icon(Icons.close_rounded, size: 18, color: Colors.red),
            label: const Text('Rejeter', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
          const SizedBox(width: 10),
          Expanded(child: ElevatedButton.icon(
            onPressed: onAccept,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Accepter', style: TextStyle(fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(backgroundColor: kSuccess, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
        ]),
      ],
    ]),
  );
}

class _StatCard extends StatelessWidget {
  final String label, value; final IconData icon; final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(child: Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 22), const SizedBox(height: 8),
      Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: const TextStyle(fontSize: 11, color: kMuted, fontWeight: FontWeight.w500)),
    ])));
}

// ============================================================
//  PROFILE
// ============================================================
class ProfilePage extends StatefulWidget {
  final AuthToken auth;
  const ProfilePage({super.key, required this.auth});
  @override State<ProfilePage> createState() => _ProfileState();
}
class _ProfileState extends State<ProfilePage> {
  Map<String, dynamic>? _profile; bool _loading = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final d = await Api.getProfile(); setState(() => _profile = d); }
    catch (_) {}
    setState(() => _loading = false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: kBg,
    appBar: AppBar(title: const Text('Mon Profil'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)]),
    body: SingleChildScrollView(padding: const EdgeInsets.all(20), children: [
      Container(padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 16)]),
        child: Column(children: [
          Container(width: 80, height: 80,
            decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kPrimary, Color(0xFF4D9EFF)]),
                borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.person, color: Colors.white, size: 40)),
          const SizedBox(height: 12),
          Text(_profile?['username'] ?? widget.auth.username,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kDark)),
          if (_profile?['email'] != null && _profile!['email'].toString().isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 4),
                child: Text(_profile!['email'], style: const TextStyle(color: kMuted, fontSize: 13))),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: kSuccess.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Text(widget.auth.role == 'doctor' ? '🩺 Médecin' : '🧑‍⚕️ Patient',
                style: const TextStyle(color: kSuccess, fontWeight: FontWeight.w600, fontSize: 13))),
          if (_profile?['specialization'] != null) ...[
            const SizedBox(height: 8),
            Text(_profile!['specialization'], style: const TextStyle(color: kPrimary, fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ])),
      const SizedBox(height: 20),
      if (_loading) const Center(child: CircularProgressIndicator(color: kPrimary))
      else if (widget.auth.role == 'doctor' && _profile != null) ...[
        if ((_profile!['wilaya'] ?? '').isNotEmpty)
          _InfoTile(icon: Icons.location_on, label: '${_profile!['commune'] ?? ''}, ${_profile!['wilaya']}'),
        if (_profile!['fee'] != null)
          _InfoTile(icon: Icons.attach_money, label: '${_profile!['fee']} DA / consultation'),
        if ((_profile!['phone'] ?? '').isNotEmpty)
          _InfoTile(icon: Icons.phone, label: _profile!['phone']),
      ],
      const SizedBox(height: 10),
      _MenuItem(icon: Icons.logout_rounded, label: 'Déconnexion', color: Colors.red,
          onTap: () async {
            await AuthStorage.clear();
            if (context.mounted) Navigator.pushAndRemoveUntil(
                context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
          }),
    ]),
  );
}

class _InfoTile extends StatelessWidget {
  final IconData icon; final String label;
  const _InfoTile({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
    child: Row(children: [
      Icon(icon, color: kPrimary, size: 20), const SizedBox(width: 12),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 14, color: kDark))),
    ]));
}

class _MenuItem extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap; final Color? color;
  const _MenuItem({required this.icon, required this.label, required this.onTap, this.color});
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
    child: ListTile(leading: Icon(icon, color: color ?? kPrimary, size: 22),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: color ?? kDark)),
      trailing: Icon(Icons.chevron_right_rounded, color: (color ?? kMuted).withOpacity(0.5)),
      onTap: onTap, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
}
