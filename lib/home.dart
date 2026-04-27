import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:Excel_file/display_screen.dart';
 import 'package:Excel_file/dsplay_local_screen.dart';

// 🔥 فحص الإنترنت الحقيقي
Future<bool> hasInternet() async {
  try {
    final result = await InternetAddress.lookup('google.com');
    return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
  } catch (_) {
    return false;
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 16, 146, 83),
        centerTitle: true,
        title: const Text('قراءة ملف إكسل'),
      ),
      body: Center(
        child: ElevatedButton.icon(
          icon: const Icon(Icons.upload_file),
          label: const Text('اختر ملف المنتج'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color.fromARGB(255, 16, 146, 83),
            foregroundColor: Colors.white,
          ),
          onPressed: () => _pickAndParseExcel(context),
        ),
      ),
    );
  }

  Future<void> _pickAndParseExcel(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result == null) return;

      var bytes = File(result.files.single.path!).readAsBytesSync();
      var excel = Excel.decodeBytes(bytes);

      var table = excel.tables[excel.tables.keys.first];

      List<Map<String, dynamic>> localProducts = [];

      if (table != null) {
        for (int i = 1; i < table.maxRows; i++) {
          var row = table.rows[i];

          String name = row[0]?.value.toString().trim() ?? '';
          double price =
              double.tryParse(row[1]?.value.toString() ?? '0') ?? 0.0;

          if (name.isEmpty) continue;

          localProducts.add({'name': name, 'price': price});
        }
      }

      //   تحقق من الإنترنت
      bool online = await hasInternet();

      if (!online) {
        //   بدون إنترنت → عرض محلي
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DisplayLocalScreen(products: localProducts),
          ),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لا يوجد إنترنت - عرض من الملف'),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        // ✅ رفع إلى Firebase
        var collection = FirebaseFirestore.instance.collection('products');

        for (var product in localProducts) {
          await collection
              .doc(product['name'])
              .set(product, SetOptions(merge: true));
        }

        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DisplayScreen()),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم الرفع والعرض من Firebase'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
