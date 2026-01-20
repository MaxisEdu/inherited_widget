import 'package:flutter/widgets.dart';
import 'api.dart';

class ApiProvider extends StatefulWidget {
  final Widget child;

  const ApiProvider({super.key, required this.child});

  static ApiProviderController of(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<_ApiInherited>();
    assert(inherited != null, 'No ApiProvider found in context');
    return inherited!.controller;
  }

  @override
  State<ApiProvider> createState() => _ApiProviderState();
}

class _ApiProviderState extends State<ApiProvider> {
  final Api _api = Api();
  int _version = 0;

  late final ApiProviderController _controller = ApiProviderController._(
    api: _api,
    notify: () => setState(() => _version++),
  );

  @override
  Widget build(BuildContext context) {
    return _ApiInherited(
      controller: _controller,
      version: _version,
      child: widget.child,
    );
  }
}

class ApiProviderController {
  final Api api;
  final VoidCallback _notify;

  ApiProviderController._({required this.api, required VoidCallback notify})
      : _notify = notify;

  Future<void> fetchDateAndTime() async {
    await api.getDateAndTime();
    _notify(); 
  }
}

class _ApiInherited extends InheritedWidget {
  final ApiProviderController controller;
  final int version;

  const _ApiInherited({
    required this.controller,
    required this.version,
    required super.child,
  });

  @override
  bool updateShouldNotify(_ApiInherited oldWidget) {
    return version != oldWidget.version;
  }
}
