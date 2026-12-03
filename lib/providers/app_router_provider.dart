import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/services/app_router_service.dart';
import 'package:flick/services/uac2_service.dart';

final appRouterServiceProvider = Provider<AppRouterService>(
  (ref) => AppRouterService.instance,
);

final appRouterDevicesProvider =
    FutureProvider.autoDispose<List<Uac2DeviceInfo>>(
      (ref) => Uac2Service.instance.listDevices(refresh: true),
    );
