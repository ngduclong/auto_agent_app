import 'package:flutter/material.dart';
import '../datas/global_data.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _txtHostUrl = TextEditingController();
  final TextEditingController _txtSerial = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadDatal();
  }

  Future<void> _loadDatal() async {
    String hostUrl = await getHostUrl();
    String serial = await getSerial();
    setState(() {
      _txtHostUrl.text = hostUrl;
      _txtSerial.text = serial;
    });
  }

  Future<void> _saveData() async {
    await setHostUrl(_txtHostUrl.text);
    await setSerial(_txtSerial.text);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Setting Saved!')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Settings'),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.save),
              label: const Text(
                'Save',
              ),
              onPressed: _saveData,
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 18, horizontal: 12),
                    child: Column(
                      children: [
                        TextField(
                          controller: _txtHostUrl,
                          decoration:
                              const InputDecoration(labelText: 'Host Url'),
                        ),
                        TextField(
                          controller: _txtSerial,
                          decoration: const InputDecoration(
                              labelText: 'Mã CCDC Thiết Bị'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
