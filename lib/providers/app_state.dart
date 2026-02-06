import 'package:flutter/material.dart';
import '../models/medication.dart';
import '../models/activity_log.dart';
import '../models/user.dart';
import '../models/chat_message.dart';

class AppState extends ChangeNotifier {
  User? _currentUser;
  List<Medication> _medications = [];
  List<ActivityLog> _activityLogs = [];
  List<ChatMessage> _chatMessages = [];
  bool _isLoggedIn = false;

  // Getters
  User? get currentUser => _currentUser;
  List<Medication> get medications => _medications;
  List<ActivityLog> get activityLogs => _activityLogs;
  List<ChatMessage> get chatMessages => _chatMessages;
  bool get isLoggedIn => _isLoggedIn;
  bool get isPatient => _currentUser?.role == UserRole.patient;
  bool get isCaregiver => _currentUser?.role == UserRole.caregiver;

  // Authentication
  void login(String phoneNumber, UserRole role, {String? email}) {
    _currentUser = User(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: role == UserRole.patient ? 'Bapak Ahmad' : 'Ibu Siti',
      email: email ?? 'user@pulangsehat.com',
      phoneNumber: phoneNumber,
      role: role,
    );
    _isLoggedIn = true;
    
    // Initialize mock data for caregiver
    if (role == UserRole.caregiver) {
      _initializeMockActivityLogs();
    }
    
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    _isLoggedIn = false;
    _medications = [];
    _activityLogs = [];
    _chatMessages = [];
    notifyListeners();
  }

  void setUserRole(UserRole role) {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(role: role);
      notifyListeners();
    }
  }

  void updateUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  // Medications
  void addMedication(Medication medication) {
    _medications.add(medication);
    notifyListeners();
  }

  void updateMedicationStatus(String id, MedicationStatus status) {
    final index = _medications.indexWhere((m) => m.id == id);
    if (index != -1) {
      _medications[index] = _medications[index].copyWith(status: status);
      
      // Add activity log for caregiver
      if (status == MedicationStatus.completed) {
        _activityLogs.insert(0, ActivityLog(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          message: 'Bapak baru saja meminum ${_medications[index].name} (${_medications[index].formattedTime})',
          timestamp: DateTime.now(),
          type: ActivityType.medication,
        ));
      } else if (status == MedicationStatus.missed) {
        _activityLogs.insert(0, ActivityLog(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          message: 'Peringatan: Pasien melewatkan ${_medications[index].name}!',
          timestamp: DateTime.now(),
          type: ActivityType.alert,
        ));
      }
      
      notifyListeners();
    }
  }

  void addMockMedication() {
    final now = DateTime.now();
    final medications = [
      Medication(
        id: '1',
        name: 'Paracetamol',
        dose: '500mg',
        frequency: '3x sehari',
        timeOfDay: 'Sesudah makan',
        instructions: 'Minum setelah makan',
        scheduledTime: DateTime(now.year, now.month, now.day, 8, 0),
      ),
      Medication(
        id: '2',
        name: 'Amoxicillin',
        dose: '250mg',
        frequency: '2x sehari',
        timeOfDay: 'Pagi dan malam',
        instructions: 'Minum dengan air putih',
        scheduledTime: DateTime(now.year, now.month, now.day, 12, 0),
      ),
      Medication(
        id: '3',
        name: 'Vitamin C',
        dose: '1000mg',
        frequency: '1x sehari',
        timeOfDay: 'Pagi hari',
        instructions: 'Minum setelah sarapan',
        scheduledTime: DateTime(now.year, now.month, now.day, 19, 0),
      ),
    ];
    
    _medications = medications;
    notifyListeners();
  }

  // Activity Logs
  void _initializeMockActivityLogs() {
    final now = DateTime.now();
    _activityLogs = [
      ActivityLog(
        id: '1',
        message: 'Bapak baru saja meminum Paracetamol (08:05)',
        timestamp: now.subtract(const Duration(hours: 2)),
        type: ActivityType.medication,
      ),
      ActivityLog(
        id: '2',
        message: 'Jadwal minum obat Amoxicillin dalam 30 menit',
        timestamp: now.subtract(const Duration(hours: 4)),
        type: ActivityType.info,
      ),
      ActivityLog(
        id: '3',
        message: 'Bapak sudah meminum Vitamin C pagi ini',
        timestamp: now.subtract(const Duration(hours: 6)),
        type: ActivityType.medication,
      ),
    ];
  }

  void addActivityLog(ActivityLog log) {
    _activityLogs.insert(0, log);
    notifyListeners();
  }

  // Chat
  void addChatMessage(ChatMessage message) {
    _chatMessages.add(message);
    notifyListeners();
  }

  void sendMessageAndGetAIResponse(String userMessage) {
    // Add user message
    _chatMessages.add(ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: userMessage,
      isUser: true,
      timestamp: DateTime.now(),
    ));
    notifyListeners();

    // Simulate AI response after delay
    Future.delayed(const Duration(seconds: 2), () {
      String aiResponse = _getAIResponse(userMessage);
      _chatMessages.add(ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: aiResponse,
        isUser: false,
        timestamp: DateTime.now(),
      ));
      notifyListeners();
    });
  }

  String _getAIResponse(String userMessage) {
    final lowerMessage = userMessage.toLowerCase();
    
    if (lowerMessage.contains('durian') || lowerMessage.contains('buah')) {
      return 'Berdasarkan kondisi jantung pasien dan obat yang dikonsumsi, sebaiknya hindari durian. Buah ini dapat berinteraksi dengan obat tekanan darah.';
    } else if (lowerMessage.contains('obat') || lowerMessage.contains('efek')) {
      return 'Paracetamol yang dikonsumsi berfungsi sebagai pereda nyeri. Efek samping umumnya ringan seperti mual. Segera hubungi dokter jika mengalami reaksi alergi.';
    } else if (lowerMessage.contains('makan') || lowerMessage.contains('diet')) {
      return 'Untuk pemulihan pasca rawat inap, disarankan mengonsumsi makanan bergizi seimbang. Hindari makanan berlemak tinggi dan perbanyak sayur serta buah.';
    } else if (lowerMessage.contains('olahraga') || lowerMessage.contains('aktivitas')) {
      return 'Aktivitas ringan seperti jalan santai sangat dianjurkan. Hindari aktivitas berat selama 2 minggu ke depan. Konsultasikan dengan dokter untuk program rehabilitasi.';
    } else {
      return 'Terima kasih atas pertanyaannya. Berdasarkan riwayat medis pasien, saya menyarankan untuk tetap mengikuti jadwal obat dan kontrol rutin ke dokter. Ada pertanyaan lain?';
    }
  }
}
