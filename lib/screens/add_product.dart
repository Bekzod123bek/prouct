import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:product/screens/permission_helper.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../provider/product_provider.dart';

class AddProductScreen extends StatefulWidget {
  final Product? product;

  AddProductScreen({this.product});

  @override
  _AddProductScreenState createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _descriptionController = TextEditingController();

  File? _imageFile;
  String? _existingImagePath;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _nameController.text = widget.product!.name;
      _priceController.text = widget.product!.price.toString();
      _quantityController.text = widget.product!.quantity.toString();
      _descriptionController.text = widget.product!.description ?? '';
      _existingImagePath = widget.product!.imagePath;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    bool hasPermission = await PermissionHelper.requestStoragePermission();

    if (!hasPermission) {
      PermissionHelper.showPermissionDialog(context);
      return;
    }

    final XFile? image = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        _imageFile = File(image.path);
        _existingImagePath = null;
      });
    }
  }

  Future<String?> _saveImage(File imageFile) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedImage = await imageFile.copy('${directory.path}/$fileName');
      return savedImage.path;
    } catch (e) {
      print('Rasm saqlashda xatolik: $e');
      return null;
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    String? imagePath = _existingImagePath;

    if (_imageFile != null) {
      imagePath = await _saveImage(_imageFile!);
    }

    final product = Product(
      id: widget.product?.id,
      name: _nameController.text,
      price: double.parse(_priceController.text),
      quantity: int.parse(_quantityController.text),
      description: _descriptionController.text.isEmpty
          ? null
          : _descriptionController.text,
      imagePath: imagePath,
    );

    final provider = Provider.of<ProductProvider>(context, listen: false);

    if (widget.product == null) {
      await provider.addProduct(product);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Mahsulot qo\'shildi!'), backgroundColor: Colors.green),
      );
    } else {
      await provider.updateProduct(product);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Mahsulot yangilandi!'), backgroundColor: Colors.blue),
      );
    }

    setState(() => _isLoading = false);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? 'Mahsulot qo\'shish' : 'Mahsulotni tahrirlash'),
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Rasm qo'shish
              GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (context) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            leading: Icon(Icons.photo_library),
                            title: Text('Galereyadan tanlash'),
                            onTap: () {
                              Navigator.pop(context);
                              _pickImage(ImageSource.gallery);
                            },
                          ),
                          ListTile(
                            leading: Icon(Icons.camera_alt),
                            title: Text('Kamera'),
                            onTap: () {
                              Navigator.pop(context);
                              _pickImage(ImageSource.camera);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[400]!),
                  ),
                  child: _imageFile != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(_imageFile!, fit: BoxFit.cover),
                  )
                      : _existingImagePath != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_existingImagePath!),
                      fit: BoxFit.cover,
                    ),
                  )
                      : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate,
                          size: 60, color: Colors.grey),
                      SizedBox(height: 10),
                      Text('Rasm qo\'shish',
                          style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),

              // Mahsulot nomi
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Mahsulot nomi *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.shopping_bag),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Mahsulot nomini kiriting';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Narxi
              TextFormField(
                controller: _priceController,
                decoration: InputDecoration(
                  labelText: 'Narxi *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                  suffixText: 'so\'m',
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Narxni kiriting';
                  }
                  if (double.tryParse(value) == null) {
                    return 'To\'g\'ri narx kiriting';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Miqdori
              TextFormField(
                controller: _quantityController,
                decoration: InputDecoration(
                  labelText: 'Miqdori *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                  suffixText: 'dona',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Miqdorni kiriting';
                  }
                  if (int.tryParse(value) == null) {
                    return 'To\'g\'ri miqdor kiriting';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Tavsif
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Tavsif',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 3,
              ),
              SizedBox(height: 30),

              // Saqlash tugmasi
              ElevatedButton(
                onPressed: _saveProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  widget.product == null ? 'Saqlash' : 'Yangilash',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}