import 'package:flutter/material.dart';
import 'api_provider.dart';

void main() {
  runApp(
    MaterialApp(
      title: 'Flutter App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ApiProvider(child: HomePage()),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ApiProvider.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(controller.api.dateAndTime ?? ''),
      ),
      body: GestureDetector(
        onTap: controller.fetchDateAndTime,
        child: const SizedBox.expand(
          child: ColoredBox(
            color: Colors.white,
            child: Center(child: DateTimeWidget()),
          ),
        ),
      ),
    );
  }
}

class DateTimeWidget extends StatelessWidget {
  const DateTimeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final api = ApiProvider.of(context).api;
    return Text(api.dateAndTime ?? 'Tap on screen to fetch date and time');
  }
}
