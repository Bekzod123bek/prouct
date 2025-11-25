import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

import '../provider/product_provider.dart';

class InventoryScreen extends StatefulWidget {
  @override
  _InventoryScreenState createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final formatCurrency = NumberFormat.currency(locale: 'uz_UZ', symbol: '', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
    });
  }

  Future<void> _exportToExcel() async {
    final provider = Provider.of<ProductProvider>(context, listen: false);

    if (provider.products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export qilish uchun mahsulot yo\'q')),
      );
      return;
    }

    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Mahsulotlar'];

    // Header
    sheetObject.appendRow([
      TextCellValue('ID'),
      TextCellValue('Nomi'),
      TextCellValue('Narxi'),
      TextCellValue('Miqdori'),
      TextCellValue('Jami Qiymat'),
      TextCellValue('Tavsif'),
    ]);

    // Ma'lumotlar
    for (var product in provider.products) {
      sheetObject.appendRow([
        IntCellValue(product.id ?? 0),
        TextCellValue(product.name),
        DoubleCellValue(product.price),
        IntCellValue(product.quantity),
        DoubleCellValue(product.price * product.quantity),
        TextCellValue(product.description ?? ''),
      ]);
    }

    // Saqlash
    try {
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'Mahsulotlar_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final filePath = '${directory.path}/$fileName';

      final fileBytes = excel.encode();
      if (fileBytes != null) {
        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(fileBytes);

        await Share.shareXFiles(
          [XFile(filePath)],
          text: 'Mahsulotlar ro\'yxati',
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Excel fayli yaratildi!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Xatolik: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Qidiruv
        Padding(
          padding: EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Qidirish...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey[100],
            ),
            onChanged: (value) {
              Provider.of<ProductProvider>(context, listen: false)
                  .searchProducts(value);
            },
          ),
        ),

        // Statistika
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Consumer<ProductProvider>(
            builder: (context, provider, child) {
              final totalProducts = provider.products.length;
              final totalQuantity = provider.products.fold<int>(
                0,
                    (sum, product) => sum + product.quantity,
              );
              final totalValue = provider.products.fold<double>(
                0,
                    (sum, product) => sum + (product.price * product.quantity),
              );

              return Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(
                            'Mahsulotlar',
                            '$totalProducts',
                            Icons.shopping_bag,
                            Colors.blue,
                          ),
                          _buildStatItem(
                            'Jami miqdor',
                            '$totalQuantity',
                            Icons.inventory_2,
                            Colors.orange,
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      _buildStatItem(
                        'Jami qiymat',
                        '${formatCurrency.format(totalValue)} so\'m',
                        Icons.attach_money,
                        Colors.green,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 16),

        // Jadval
        Expanded(
          child: Consumer<ProductProvider>(
            builder: (context, provider, child) {
              if (provider.isLoading) {
                return Center(child: CircularProgressIndicator());
              }

              if (provider.products.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory, size: 100, color: Colors.grey[400]),
                      SizedBox(height: 20),
                      Text(
                        'Ombor bo\'sh',
                        style: TextStyle(fontSize: 20, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(Colors.blue[50]),
                      columns: [
                        DataColumn(label: Text('Nomi', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Narxi', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Miqdori', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Jami', style: TextStyle(fontWeight: FontWeight.bold))),
                      ],
                      rows: provider.products.map((product) {
                        return DataRow(
                          cells: [
                            DataCell(Text(product.name)),
                            DataCell(Text('${formatCurrency.format(product.price)} so\'m')),
                            DataCell(
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: product.quantity < 10 ? Colors.red[100] : Colors.green[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${product.quantity}',
                                  style: TextStyle(
                                    color: product.quantity < 10 ? Colors.red[900] : Colors.green[900],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                '${formatCurrency.format(product.price * product.quantity)} so\'m',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Export tugmasi
        Padding(
          padding: EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: _exportToExcel,
            icon: Icon(Icons.file_download, color: Colors.white),
            label: Text('Excel ga export qilish', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 40, color: color),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.grey[600]),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}