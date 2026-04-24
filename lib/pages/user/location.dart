import 'package:flutter/material.dart';

class LocationPage extends StatefulWidget {
  const LocationPage({super.key});

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  final TextEditingController countryController = TextEditingController();
  final TextEditingController regionController = TextEditingController();
  final TextEditingController subDivisionController = TextEditingController();
  final TextEditingController quarterController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  @override
  void dispose() {
    countryController.dispose();
    regionController.dispose();
    subDivisionController.dispose();
    quarterController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(
        color: Colors.white,
       ),
       
        title: Text(
          "Location Details",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color.fromARGB(255, 255, 255, 255),
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: Color.fromARGB(255, 0, 120, 215),
        elevation: 4,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Enter your location details",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 0, 120, 215),
                ),
              ),
              const SizedBox(height: 20),
              // Country Input Field
              buildTextField(
                controller: countryController,
                labelText: "Country",
                hintText: "Enter your country",
              ),
              const SizedBox(height: 20),
              // Region Input Field
              buildTextField(
                controller: regionController,
                labelText: "Region",
                hintText: "Enter your region",
              ),
              const SizedBox(height: 20),
              // Sub-Division Input Field
              buildTextField(
                controller: subDivisionController,
                labelText: "Sub-Division",
                hintText: "Enter your sub-division",
              ),
              const SizedBox(height: 20),
              // Quarter Input Field
              buildTextField(
                controller: quarterController,
                labelText: "Quarter",
                hintText: "Enter your quarter",
              ),
              const SizedBox(height: 20),
              // Address Input Field
              buildTextField(
                controller: addressController,
                labelText: "Address",
                hintText: "Enter your address",
                maxLines: 3,
              ),
              const SizedBox(height: 30),
              // Save Button
              Center(
                child: ElevatedButton(
                  onPressed: () {
                    // Handle save or submit action here
                    // Location data saved silently
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 0, 120, 215),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 15,
                    ),
                    elevation: 5,
                  ),
                  child: Text(
                    "Save",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTextField({
    required TextEditingController controller,
    required String labelText,
    String? hintText,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Color.fromARGB(255, 0, 120, 215), width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 10,
        ),
      ),
      maxLines: maxLines,
    );
  }
}
