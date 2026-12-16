import 'package:flutter/material.dart';

import '../../home/domain/usecases/load_home_overview.dart';
import 'chat_controller.dart';
import 'screens/chat_screen.dart';

/// The chat, with the name of the person on the other side.
///
/// The thread itself does not carry a name, and a header that says "Chat" when
/// the app knows exactly who he is talking to is a header that tells him
/// nothing. The coach comes from the same read the home screen uses.
class ChatHost extends StatefulWidget {
  const ChatHost({
    super.key,
    this.controller,
    this.loadOverview,
    this.onCheckInMeal,
  });

  final ChatController? controller;
  final LoadHomeOverview? loadOverview;
  final VoidCallback? onCheckInMeal;

  @override
  State<ChatHost> createState() => _ChatHostState();
}

class _ChatHostState extends State<ChatHost> {
  String? _coachName;

  @override
  void initState() {
    super.initState();
    _loadCoach();
  }

  Future<void> _loadCoach() async {
    final load = widget.loadOverview;
    if (load == null) return;
    try {
      final overview = await load(today: DateTime.now());
      if (!mounted) return;
      setState(() => _coachName = overview.coach?.name);
    } catch (_) {
      // No name is a header with the app's own title, not a failed screen: the
      // thread is still readable.
    }
  }

  @override
  Widget build(BuildContext context) => ChatScreen(
        controller: widget.controller,
        coachName: _coachName,
        onCheckInMeal: widget.onCheckInMeal,
      );
}
