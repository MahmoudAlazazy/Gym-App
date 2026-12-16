import 'client_answers.dart';

/// One client on the coach's list.
///
/// A client is here because he holds an active subscription to this coach,
/// which is also the rule that lets the coach read his profile at all.
class CoachClient {
  const CoachClient({
    required this.id,
    this.fullName,
    this.avatarUrl,
    this.planName,
    this.planNameAr,
    this.programTitle,
    this.programTitleAr,
    this.programWeek,
    this.programWeeks,
    this.sessionsThisWeek = 0,
    this.lastTrainedOn,
    this.joinedOn,
    this.answers,
    this.unreadMessages = 0,
    this.lastMessage,
    this.lastMessageAt,
    this.nextSessionOn,
    this.nextSessionTitle,
    this.phone,
  });

  final String id;
  final String? fullName;
  final String? avatarUrl;
  final String? phone;

  /// The plan he subscribed to, e.g. "Pro".
  final String? planName;

  /// The membership's name in Arabic, when the coach gave one.
  final String? planNameAr;

  /// The membership's name in the language the screen is speaking. A plan the
  /// coach named in his own words keeps them.
  String? planNameIn(bool arabic) {
    final arabicName = planNameAr?.trim() ?? '';
    if (!arabic) return planName;
    return arabicName.isEmpty ? planName : arabicName;
  }

  final String? programTitle;

  /// The same programme name in Arabic, when the server has one.
  final String? programTitleAr;

  /// The programme's name in the language the screen is speaking. A programme
  /// the coach named himself has no Arabic twin and stays as he wrote it.
  String? programTitleIn(bool arabic) {
    final arabicTitle = programTitleAr?.trim() ?? '';
    if (!arabic) return programTitle;
    return arabicTitle.isEmpty ? programTitle : arabicTitle;
  }
  final int? programWeek;
  final int? programWeeks;

  final int sessionsThisWeek;
  final DateTime? lastTrainedOn;
  final DateTime? joinedOn;

  final ClientAnswers? answers;

  final int unreadMessages;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  final DateTime? nextSessionOn;
  final String? nextSessionTitle;

  bool get hasProgram => programTitle != null;
  bool get hasAnswers => answers != null;

  String get name {
    final value = fullName?.trim();
    if (value == null || value.isEmpty) return '';
    return value;
  }
}
