import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ControlPage extends StatefulWidget {
  const ControlPage({super.key});

  @override
  _ControlPageState createState() => _ControlPageState();
}

class _ControlPageState extends State<ControlPage> {
  String selectedStandard = 'TBS';
  final humidityController = TextEditingController();
  final temperatureController = TextEditingController();
  final moistureController = TextEditingController();

  bool isPowerOn = false;
  bool isLoading = false;

  final Map<String, Map<String, String>> standardValues = {
    'TBS': {'humidity': '50', 'temperature': '45', 'moisture': '15'},
    'ZBS': {'humidity': '50', 'temperature': '45', 'moisture': '15'},
    'EAS': {'humidity': '50', 'temperature': '40', 'moisture': '14'},
  };

  @override
  void initState() {
    super.initState();
    _applyStandardValues();
    _checkPowerStatus();
  }

  void _checkPowerStatus() async {
    final snapshot = await FirebaseDatabase.instance.ref("machine_power").get();
    if (snapshot.exists && snapshot.value == "on") {
      setState(() => isPowerOn = true);
    }
  }

  void _applyStandardValues() {
    if (standardValues.containsKey(selectedStandard)) {
      final values = standardValues[selectedStandard]!;
      humidityController.text = values['humidity']!;
      temperatureController.text = values['temperature']!;
      moistureController.text = values['moisture']!;
    } else {
      humidityController.clear();
      temperatureController.clear();
      moistureController.clear();
    }
  }

  void turnMachineOn() async {
    setState(() => isLoading = true);
    await Future.delayed(const Duration(seconds: 2)); // simulate loading
    await FirebaseDatabase.instance.ref("machine_power").set("on");
    setState(() {
      isPowerOn = true;
      isLoading = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Machine is ON")));
  }

  void turnMachineOff() async {
    await FirebaseDatabase.instance.ref("machine_power").set("off");
    setState(() {
      isPowerOn = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Machine is OFF")));
  }

  void sendDataToFirebase() {
    final data = {
      "standard": selectedStandard,
      "humidity": humidityController.text,
      "temperature": temperatureController.text,
      "moisture": moistureController.text,
    };

    FirebaseDatabase.instance
        .ref("machine_settings")
        .set(data)
        .then((_) {
          FirebaseDatabase.instance.ref("progress").set({
            "percentage": 0,
            "humidity": data["humidity"],
            "moisture": data["moisture"],
          });

          Navigator.pushNamed(context, '/progress');
        })
        .catchError((error) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Failed to send: $error")));
        });
  }

  Widget buildInputField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        enabled: isPowerOn,
        style: GoogleFonts.poppins(),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.poppins(color: Colors.grey[800]),
          filled: true,
          fillColor: Colors.grey[100],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget buildStandardSelector() {
    return Wrap(
      spacing: 10,
      children: ['TBS', 'ZBS', 'EAS', 'Custom'].map((std) {
        return ChoiceChip(
          label: Text(std, style: GoogleFonts.poppins()),
          selected: selectedStandard == std,
          onSelected: isPowerOn
              ? (_) {
                  setState(() {
                    selectedStandard = std;
                    _applyStandardValues();
                  });
                }
              : null,
          selectedColor: Colors.blueAccent,
          backgroundColor: Colors.grey[200],
          labelStyle: TextStyle(
            color: selectedStandard == std ? Colors.white : Colors.black,
          ),
        );
      }).toList(),
    );
  }

  Widget buildPowerButtons() {
    return Column(
      children: [
        if (!isPowerOn)
          ElevatedButton.icon(
            onPressed: isLoading ? null : turnMachineOn,
            icon: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.power, color: Colors.white),
            label: Text(
              isLoading ? "Powering ON..." : "Power ON",
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        if (isPowerOn)
          ElevatedButton.icon(
            onPressed: turnMachineOff,
            icon: const Icon(Icons.power_off, color: Colors.white),
            label: Text(
              "Power OFF",
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "User Configurable Fish Dehydrator",
          style: GoogleFonts.poppins(),
        ),
        centerTitle: true,
        backgroundColor: Colors.blue.shade700,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            buildPowerButtons(),
            const SizedBox(height: 30),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Select Standard",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    buildStandardSelector(),
                    const SizedBox(height: 20),
                    buildInputField("Humidity (%)", humidityController),
                    buildInputField("Temperature (°C)", temperatureController),
                    buildInputField("Moisture (%)", moistureController),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isPowerOn ? sendDataToFirebase : null,
                icon: const Icon(
                  Icons.cloud_upload_outlined,
                  color: Colors.white,
                ),
                label: Text(
                  "Save & Start Machine",
                  style: GoogleFonts.poppins(fontSize: 16, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPowerOn
                      ? Colors.blue.shade700
                      : Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
