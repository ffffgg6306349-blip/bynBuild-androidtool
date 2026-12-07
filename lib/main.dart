import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const SalahiyatiApp());

class SalahiyatiApp extends StatelessWidget {
  const SalahiyatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6750A4);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'صلاحياتي',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFF7F6FA),
        fontFamily: null,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: PermissionHome(),
      ),
    );
  }
}

class AppRecord {
  final String name;
  final String packageName;
  final List<String> permissions;

  const AppRecord({
    required this.name,
    required this.packageName,
    required this.permissions,
  });

  factory AppRecord.fromMap(Map<dynamic, dynamic> map) => AppRecord(
        name: map['name'] as String? ?? 'تطبيق بلا اسم',
        packageName: map['packageName'] as String? ?? '',
        permissions: (map['permissions'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class PermissionHome extends StatefulWidget {
  const PermissionHome({super.key});

  @override
  State<PermissionHome> createState() => _PermissionHomeState();
}

class _PermissionHomeState extends State<PermissionHome> {
  static const _channel = MethodChannel('com.salahiyati/control');
  List<AppRecord> _apps = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  bool _onlySensitive = false;

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  Future<void> _loadApps() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getApps');
      final apps = (result ?? [])
          .map((e) => AppRecord.fromMap(Map<dynamic, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _apps = apps;
        _loading = false;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message ?? 'تعذر قراءة التطبيقات';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'حدث خطأ أثناء قراءة التطبيقات. أعد المحاولة.';
      });
    }
  }

  Future<void> _openSettings(String packageName) async {
    try {
      await _channel.invokeMethod('openSettings', {'packageName': packageName});
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح إعدادات التطبيق')),
      );
    }
  }

  List<AppRecord> get _visibleApps {
    final q = _query.trim().toLowerCase();
    return _apps.where((app) {
      final matchesQuery = q.isEmpty ||
          app.name.toLowerCase().contains(q) ||
          app.packageName.toLowerCase().contains(q);
      final matchesFilter = !_onlySensitive || app.permissions.isNotEmpty;
      return matchesQuery && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final sensitiveCount = _apps.where((a) => a.permissions.isNotEmpty).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('صلاحياتي', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'تحديث القائمة',
            onPressed: _loading ? null : _loadApps,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: _summaryCard(sensitiveCount),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                textDirection: TextDirection.rtl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'ابحث عن تطبيق أو اسم الحزمة',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  FilterChip(
                    selected: _onlySensitive,
                    onSelected: (v) => setState(() => _onlySensitive = v),
                    avatar: const Icon(Icons.verified_user_outlined, size: 18),
                    label: const Text('لديها صلاحيات حساسة'),
                  ),
                  const Spacer(),
                  Text('${_visibleApps.length} تطبيق',
                      style: Theme.of(context).textTheme.labelLarge),
                ],
              ),
            ),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(int sensitiveCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6750A4), Color(0xFF8B79C7)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_moon_outlined, color: Colors.white, size: 30),
          const SizedBox(height: 12),
          const Text('تحكّم أوضح بخصوصيتك',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(
            'تم العثور على ${_apps.length} تطبيق، منها $sensitiveCount لديها صلاحية حساسة واحدة أو أكثر.',
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 8),
          const Text(
            'يمكنك مراجعة الصلاحيات وتغييرها من إعدادات أندرويد.',
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loadApps,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }
    final apps = _visibleApps;
    if (apps.isEmpty) {
      return const Center(child: Text('لا توجد نتائج مطابقة'));
    }
    return RefreshIndicator(
      onRefresh: _loadApps,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: apps.length,
        separatorBuilder: (_, __) => const SizedBox(height: 9),
        itemBuilder: (context, index) {
          final app = apps[index];
          return Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                child: const Icon(Icons.android_rounded),
              ),
              title: Text(app.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                app.permissions.isEmpty
                    ? 'لا توجد صلاحيات حساسة ممنوحة'
                    : '${app.permissions.length} صلاحية حساسة ممنوحة',
                style: TextStyle(
                  color: app.permissions.isEmpty ? Colors.grey[600] : Colors.deepOrange[700],
                  fontSize: 12,
                ),
              ),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(app.packageName,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(color: Colors.grey[600], fontSize: 11)),
                ),
                const SizedBox(height: 10),
                if (app.permissions.isEmpty)
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('لم يعثر النظام على صلاحيات وقت تشغيل حساسة ممنوحة لهذا التطبيق.'),
                  )
                else
                  ...app.permissions.map((p) => _permissionRow(p)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openSettings(app.packageName),
                    icon: const Icon(Icons.tune_rounded),
                    label: const Text('إدارة الصلاحيات في إعدادات أندرويد'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _permissionRow(String permission) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.orange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _permissionName(permission),
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  String _permissionName(String value) {
    const names = {
      'android.permission.CAMERA': 'الكاميرا',
      'android.permission.RECORD_AUDIO': 'الميكروفون',
      'android.permission.ACCESS_FINE_LOCATION': 'الموقع الدقيق',
      'android.permission.ACCESS_COARSE_LOCATION': 'الموقع التقريبي',
      'android.permission.READ_CONTACTS': 'قراءة جهات الاتصال',
      'android.permission.WRITE_CONTACTS': 'تعديل جهات الاتصال',
      'android.permission.READ_CALENDAR': 'قراءة التقويم',
      'android.permission.WRITE_CALENDAR': 'تعديل التقويم',
      'android.permission.READ_CALL_LOG': 'قراءة سجل المكالمات',
      'android.permission.WRITE_CALL_LOG': 'تعديل سجل المكالمات',
      'android.permission.READ_PHONE_STATE': 'حالة الهاتف',
      'android.permission.CALL_PHONE': 'إجراء المكالمات',
      'android.permission.SEND_SMS': 'إرسال الرسائل النصية',
      'android.permission.RECEIVE_SMS': 'استقبال الرسائل النصية',
      'android.permission.READ_SMS': 'قراءة الرسائل النصية',
      'android.permission.BODY_SENSORS': 'مستشعرات الجسم',
      'android.permission.ACTIVITY_RECOGNITION': 'التعرّف على النشاط البدني',
      'android.permission.READ_MEDIA_IMAGES': 'قراءة الصور',
      'android.permission.READ_MEDIA_VIDEO': 'قراءة الفيديو',
      'android.permission.READ_MEDIA_AUDIO': 'قراءة الملفات الصوتية',
      'android.permission.POST_NOTIFICATIONS': 'إرسال الإشعارات',
    };
    return names[value] ?? value.split('.').last.replaceAll('_', ' ').toLowerCase();
  }
}
