import 'package:amana_pos/barcode_scanner/data/services/barcode_permission_service.dart';
import 'package:amana_pos/barcode_scanner/presentation/bloc/barcode_scanner_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Permissions extends Mock implements BarcodePermissionService {}

void main() {
  late _Permissions permissions;

  Future<BarcodeScannerStatus> start() async {
    final bloc = BarcodeScannerBloc(permissionService: permissions);
    addTearDown(bloc.close);
    bloc.add(const BarcodeScannerStarted());
    await Future<void>.delayed(Duration.zero);
    return bloc.state.status;
  }

  setUp(() => permissions = _Permissions());

  test(
    'opening asks for the camera at once when it was never granted',
    () async {
      when(
        permissions.checkCameraPermission,
      ).thenAnswer((_) async => BarcodeCameraPermissionStatus.denied);
      when(
        permissions.requestCameraPermission,
      ).thenAnswer((_) async => BarcodeCameraPermissionStatus.granted);

      expect(await start(), BarcodeScannerStatus.scanning);
      verify(permissions.requestCameraPermission).called(1);
    },
  );

  test('a permanent refusal is shown, not asked again', () async {
    when(
      permissions.checkCameraPermission,
    ).thenAnswer((_) async => BarcodeCameraPermissionStatus.permanentlyDenied);

    expect(await start(), BarcodeScannerStatus.permissionPermanentlyDenied);
    verifyNever(permissions.requestCameraPermission);
  });
}
