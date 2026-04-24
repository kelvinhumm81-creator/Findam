// ignore_for_file: prefer_const_constructors

import 'dart:typed_data';

import 'package:findamn/models/models.dart';
import 'package:findamn/pages/reward_preview_page.dart';
import 'package:findamn/services/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class Uploadpage extends StatefulWidget {
  const Uploadpage({super.key});

  @override
  State<Uploadpage> createState() => _UploadpageState();
}

class _UploadpageState extends State<Uploadpage> {
  final itemController = TextEditingController();
  final categoryController = TextEditingController();
  final descController = TextEditingController();
  final locationController = TextEditingController();
  final rewardController = TextEditingController();

  ItemStatus _itemStatus = ItemStatus.lost;
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isUploading = false;

  double? get _rewardAmount {
    final value = rewardController.text.trim().replaceAll(',', '');
    if (value.isEmpty) return null;
    return double.tryParse(value);
  }

  @override
  void initState() {
    super.initState();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    }
  }

  Future<void> _uploadItem() async {
    final title = itemController.text.trim();
    final category = categoryController.text.trim().isEmpty ? 'Misc' : categoryController.text.trim();
    final description = descController.text.trim();
    final location = locationController.text.trim();
    final rewardAmount = _rewardAmount;

    if (title.isEmpty || description.isEmpty || _selectedImage == null || location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields and select an image.')),
      );
      return;
    }

    if (_itemStatus == ItemStatus.lost && (rewardAmount == null || rewardAmount <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid reward amount in XAF.')),
      );
      return;
    }

    if (!AuthService.isAuthenticated()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in before uploading.')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      await ImageUploadService.validateImage(_selectedImage!);
      final imagePath = await ImageUploadService.uploadImage(_selectedImage!);

      final confirmed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => RewardPreviewPage(
            title: title,
            category: category,
            location: location,
            description: description,
            status: _itemStatus,
            rewardAmount: rewardAmount,
            imagePath: imagePath,
          ),
        ),
      );

      if (confirmed == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $error')),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 0, 120, 215),
        iconTheme: IconThemeData(color: Colors.white),
        title: Center(
          child: Text(
            'Upload',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Description:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              TextField(
                controller: itemController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(15.0))),
                  labelText: 'Item name',
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: categoryController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(15.0))),
                  labelText: 'Category',
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: locationController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(15.0))),
                  labelText: 'Location',
                ),
              ),
              SizedBox(height: 10),
              DropdownButtonFormField<ItemStatus>(
                value: _itemStatus,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(15.0))),
                  labelText: 'Report type',
                ),
                items: ItemStatus.values.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(status.toString().split('.').last.toUpperCase()),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _itemStatus = value;
                    });
                  }
                },
              ),
              SizedBox(height: 10),
              TextField(
                controller: descController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(15.0))),
                  labelText: 'Description',
                ),
                maxLines: 3,
              ),
              if (_itemStatus == ItemStatus.lost) ...[
                SizedBox(height: 10),
                TextField(
                  controller: rewardController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(15.0))),
                    labelText: 'Reward amount',
                    prefixText: 'XAF ',
                    hintText: 'Enter the amount to pay via MoMo',
                  ),
                ),
                SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: const Text(
                    'Reward will be payable via MTN MoMo in XAF once a finder claim is approved and you release payment.',
                    style: TextStyle(fontSize: 14, height: 1.4),
                  ),
                ),
              ],
              SizedBox(height: 10),
              Row(
                children: [
                  _selectedImageBytes != null
                      ? Image.memory(_selectedImageBytes!, width: 100, height: 100, fit: BoxFit.cover)
                      : Container(
                          width: 100,
                          height: 100,
                          color: Colors.grey[300],
                          child: Icon(Icons.image, color: Colors.white),
                        ),
                  SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: Icon(Icons.image),
                    label: Text('Select Image'),
                  ),
                ],
              ),
              SizedBox(height: 20),
              Center(
                child: _isUploading
                    ? CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _uploadItem,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color.fromARGB(255, 0, 120, 215),
                          minimumSize: Size(300, 40),
                        ),
                        child: Text(
                          'Upload',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
