import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const PlateRecognizerApp());
}

class PlateRecognizerApp extends StatelessWidget {
  const PlateRecognizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vehicle Info Finder',
      theme: ThemeData.dark(),
      home: const PlateHomePage(),
    );
  }
}

class PlateHomePage extends StatefulWidget {
  const PlateHomePage({super.key});

  @override
  _PlateHomePageState createState() => _PlateHomePageState();
}

class _PlateHomePageState extends State<PlateHomePage> {
  File? _imageFile;
  String? _resultText = '';
  bool _loading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _loading = true;
        _resultText = '';
      });
      await _uploadImage(_imageFile!);
    }
  }

  Future<void> _uploadImage(File image) async {
    final uri = Uri.parse('http://<YOUR-IP>:5000/analyze-vehicle');
    final request = http.MultipartRequest('POST', uri);
    request.files.add(await http.MultipartFile.fromPath('upload', image.path));

    try {
      final response = await request.send();
      final respStr = await response.stream.bytesToString();
      final json = jsonDecode(respStr);

      if (json['status'] == 'success') {
        final plate = json['data']['plate_data']['plate'];
        final vehicleType = json['data']['plate_data']['vehicle_type'];
        final region = json['data']['plate_data']['region'];
        final score = json['data']['plate_data']['score'];
        final owner = json['data']['owner_info'];

        setState(() {
          _resultText = '''
🔎 Plate Detected: $plate
🚗 Vehicle Type: $vehicleType
📍 Region: $region
📊 Confidence Score: $score

👤 Owner: ${owner['owner_name'] ?? 'N/A'}
🏠 Address: ${owner['address'] ?? 'N/A'}
🛻 Model: ${owner['model'] ?? 'N/A'}
📅 Reg Date: ${owner['registration_date'] ?? 'N/A'}
⛽ Fuel: ${owner['fuel_type'] ?? 'N/A'}
🔧 Engine: ${owner['engine_no'] ?? 'N/A'}
🔩 Chassis: ${owner['chassis_no'] ?? 'N/A'}
''';
          _loading = false;
        });
      } else {
        setState(() {
          _resultText = '❌ Error: ${json['message']}';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _resultText = '❌ Exception: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle Identifier')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            if (_imageFile != null) Image.file(_imageFile!, height: 200),
            const SizedBox(height: 20),
            _loading
                ? const CircularProgressIndicator()
                : ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text("Capture Vehicle Plate"),
                  ),
            const SizedBox(height: 20),
            if (_resultText != null)
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    _resultText!,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }
}
