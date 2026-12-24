import 'package:get_it/get_it.dart';

import '../../features/auth/di/auth_module.dart';
import '../../features/chat/di/chat_module.dart';

/// The app's one dependency container.
///
/// Two features used to expose their own `GetIt` under their own name - a chat
/// container and an auth container - which read like two registries but were
/// both `GetIt.instance` underneath. Anything registered in one was visible in
/// the other, and nothing said so. There is one container, it is this one, and
/// a feature registers into it by name.
final GetIt appContainer = GetIt.instance;

/// Registers every feature that lives in the container.
///
/// The service locator still builds the repositories and use cases; the
/// features listed here only take those pieces and hand out their cubits, so
/// the wiring stays in one call instead of one call per feature in `main`.
void registerFeatureModules([GetIt? container]) {
  final target = container ?? appContainer;
  registerChatModule(target);
  registerAuthModule(target);
}

/// Empties the container. For tests that register into the same global
/// instance the app uses.
Future<void> resetAppContainer() => appContainer.reset();
