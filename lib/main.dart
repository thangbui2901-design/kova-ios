import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'data/repositories/finance_repository.dart';
import 'data/services/biometric_auth_service.dart';
import 'data/services/kova_native_service.dart';
import 'data/services/local_vault_service.dart';
import 'data/services/secure_crypto_service.dart';
import 'domain/use_cases/vietnamese_quick_parser.dart';
import 'ui/core/state/kova_view_model.dart';
import 'ui/core/theme/kova_theme.dart';
import 'ui/kova_app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final cryptoService = SecureCryptoService();
  final vaultService = LocalVaultService(crypto: cryptoService);
  final biometricService = BiometricAuthService();
  final nativeService = KovaNativeService();
  final repository = FinanceRepository(
    vaultService: vaultService,
    cryptoService: cryptoService,
    biometricService: biometricService,
  );
  final viewModel = KovaViewModel(
    repository: repository,
    parser: const VietnameseQuickParser(),
    nativeService: nativeService,
  );
  await viewModel.initialize();

  runApp(KovaApp(viewModel: viewModel));
}

class KovaApp extends StatelessWidget {
  const KovaApp({super.key, required this.viewModel});

  final KovaViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kova',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: KovaPalette.platformFontFamily,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      ),
      home: KovaAppShell(viewModel: viewModel),
    );
  }
}
