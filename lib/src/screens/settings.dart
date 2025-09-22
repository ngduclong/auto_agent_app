import 'package:flutter/material.dart';
import '../commons/ultis.dart';
import '../datas//global_data.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _txtHostUrl = TextEditingController();
  final TextEditingController _txtSerial = TextEditingController();
  final TextEditingController _txtStartLiveTime = TextEditingController();
  final TextEditingController _txtEndLiveTime = TextEditingController();
  bool _isEndTimeEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadDatal();
  }

  Future<void> _loadDatal() async {
    String hostUrl = await getHostUrl();
    String serial = await getSerial();
    String aliveTimeRange = await getAliveTimeRange();
    setState(() {
      _txtHostUrl.text = hostUrl;
      _txtSerial.text = serial;
      _txtStartLiveTime.clear();
      _txtEndLiveTime.clear();
      _isEndTimeEnabled = false;

      if (aliveTimeRange.isNotEmpty && validateTimeRange(aliveTimeRange)) {
        final parts = aliveTimeRange.split("-");
        if (parts.length == 2) {
          _txtStartLiveTime.text = parts[0];
          _txtEndLiveTime.text = parts[1];

          if (_txtStartLiveTime.text.isEmpty) {
            _txtEndLiveTime.clear();
            _isEndTimeEnabled = false;
          } else {
            _isEndTimeEnabled = true;

            final start = parseTime2(_txtStartLiveTime.text);
            final end = parseTime2(_txtEndLiveTime.text);

            if (!validateTimeRange2(start, end)) {
              _txtEndLiveTime.clear();
            }
          }
        }
      }
    });
  }

  Future<void> _saveData() async {
    if (_txtStartLiveTime.text.isNotEmpty && _txtEndLiveTime.text.isEmpty) {
      _showError("Vui lòng chọn thời gian kết thúc!");
      return;
    }

    await setHostUrl(_txtHostUrl.text);
    await setSerial(_txtSerial.text);
    final range = "${_txtStartLiveTime.text}-${_txtEndLiveTime.text}";
    await setAliveTimeRange(range);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lưu thành công!')),
    );
  }

  Future<void> _selectStartTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _txtStartLiveTime.text.isNotEmpty
          ? parseTime2(_txtStartLiveTime.text)
          : TimeOfDay.now(),
    );

    if (picked != null) {
      _isEndTimeEnabled = true;

      setState(() {
        _txtStartLiveTime.text =
            "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";

        if (_txtEndLiveTime.text.isNotEmpty) {
          final end = parseTime2(_txtEndLiveTime.text);
          if (!validateTimeRange2(picked, end)) _txtEndLiveTime.clear();
        }
      });
    }
  }

  Future<void> _selectEndTime() async {
    if (!_isEndTimeEnabled) return;

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _txtEndLiveTime.text.isNotEmpty
          ? parseTime2(_txtEndLiveTime.text)
          : TimeOfDay.now(),
    );

    if (picked != null) {
      final start = parseTime2(_txtStartLiveTime.text);

      if (!validateTimeRange2(start, picked)) {
        _showError("Thời gian kết thúc phải >= thời gian bắt đầu!");
        return;
      }

      setState(() {
        _txtEndLiveTime.text =
            "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Cài đặt hệ thống'),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Lưu'),
              onPressed: _saveData,
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // 🟢 Nhóm cấu hình thiết bị
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Cấu hình thiết bị",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _txtHostUrl,
                          decoration: const InputDecoration(
                            labelText: 'Host URL',
                            prefixIcon: Icon(Icons.link),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _txtSerial,
                          decoration: const InputDecoration(
                            labelText: 'Mã CCDC Thiết Bị',
                            prefixIcon: Icon(Icons.confirmation_number),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // 🟢 Nhóm thời gian hoạt động
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Thời gian hoạt động",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _txtStartLiveTime,
                                readOnly: true,
                                onTap: () => _selectStartTime(),
                                decoration: InputDecoration(
                                  labelText: 'Bắt đầu',
                                  suffixIcon: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.access_time),
                                        onPressed: _selectStartTime,
                                      ),
                                      if (_txtStartLiveTime.text.isNotEmpty)
                                        IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            setState(() {
                                              _txtStartLiveTime.clear();
                                              _txtEndLiveTime.clear();
                                              _isEndTimeEnabled = false;
                                            });
                                          },
                                        ),
                                    ],
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _txtEndLiveTime,
                                readOnly: true,
                                enabled:
                                    _isEndTimeEnabled, // ✅ disable nếu start chưa có
                                onTap: () => _selectEndTime(),
                                decoration: InputDecoration(
                                  labelText: 'Kết thúc',
                                  suffixIcon: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.access_time),
                                        onPressed: _isEndTimeEnabled
                                            ? _selectEndTime
                                            : null,
                                      ),
                                      if (_txtEndLiveTime.text.isNotEmpty)
                                        IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            setState(() {
                                              _txtEndLiveTime.clear();
                                            });
                                          },
                                        ),
                                    ],
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
