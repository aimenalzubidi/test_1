import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// شاشة عرض المنتجات مع خاصية الفلترة الديناميكية
class DisplayScreen extends StatefulWidget {
  const DisplayScreen({super.key});

  @override
  State<DisplayScreen> createState() => _DisplayScreenState();
}

class _DisplayScreenState extends State<DisplayScreen> {
  // متغير التحكم في الفلترة (منتجات بسعر أعلى من أو يساوي 1000)
  bool _filterHighPrice = false;

  // مرجع لمجموعة المنتجات في Firebase
  final CollectionReference _productsCollection =
      FirebaseFirestore.instance.collection('products');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 16, 146, 83),
        centerTitle: true,
        title: const Text('قائمة المنتجات'),
        actions: [
          // أيقونة التحكم في الفلترة
          IconButton(
            icon: Icon(
              _filterHighPrice ? Icons.filter_alt : Icons.filter_alt_off,
              color: Colors.white,
            ),
            tooltip: _filterHighPrice ? 'إيقاف الفلترة' : 'عرض المنتجات الغالية (>= 1000)',
            onPressed: () {
              setState(() {
                _filterHighPrice = !_filterHighPrice;
              });
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _productsCollection.snapshots(),
        builder: (context, snapshot) {
          // حالة التحميل
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // حالة الخطأ
          if (snapshot.hasError) {
            return const Center(child: Text('حدث خطأ أثناء جلب البيانات'));
          }

          // التحقق من وجود بيانات
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('لا توجد منتجات حالياً'));
          }

          // معالجة البيانات وتطبيق الفلترة الديناميكية
          final allDocs = snapshot.data!.docs;
          final displayedDocs = _applyFilter(allDocs);

          // التحقق إذا كانت الفلترة لم ترجع نتائج
          if (displayedDocs.isEmpty) {
            return const Center(child: Text('لا توجد منتجات تطابق شرط البحث'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: displayedDocs.length,
            itemBuilder: (context, index) {
              final doc = displayedDocs[index];
              final data = doc.data() as Map<String, dynamic>;

              final String name = data['name'] ?? 'بدون اسم';
              final dynamic price = data['price'] ?? 0;

              return _buildProductCard(context, doc.id, name, price);
            },
          );
        },
      ),
    );
  }

  /// وظيفة لتطبيق الفلترة بناءً على الحالة الحالية
  List<QueryDocumentSnapshot> _applyFilter(List<QueryDocumentSnapshot> docs) {
    if (!_filterHighPrice) {
      return docs; // عرض جميع المنتجات إذا كان الفلتر مغلقاً
    }

    // عرض المنتجات التي سعرها >= 1000 فقط
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final price = data['price'] ?? 0;
      return (price is num) && price >= 1000;
    }).toList();
  }

  /// بناء كارت المنتج بتصميم نظيف
  Widget _buildProductCard(BuildContext context, String id, String name, dynamic price) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          'السعر: $price ',
          style: TextStyle(color: Colors.green[700], fontSize: 14),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () => _showEditDialog(context, id, name, price),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteProduct(context, id),
            ),
          ],
        ),
      ),
    );
  }

  /// وظيفة حذف المنتج
  Future<void> _deleteProduct(BuildContext context, String id) async {
    try {
      await _productsCollection.doc(id).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف المنتج بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('فشل حذف المنتج')),
        );
      }
    }
  }

  // ================== واجهة إضافة منتج ==================
  void _showAddDialog(BuildContext context) {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة منتج جديد', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'اسم المنتج', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'السعر', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                await _productsCollection.add({
                  'name': nameController.text,
                  'price': double.tryParse(priceController.text) ?? 0,
                  'createdAt': FieldValue.serverTimestamp(),
                });
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('إضافة', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ================== واجهة تعديل منتج ==================
  void _showEditDialog(BuildContext context, String id, String name, dynamic price) {
    final TextEditingController nameController = TextEditingController(text: name);
    final TextEditingController priceController = TextEditingController(text: price.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تعديل بيانات المنتج', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'الاسم', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'السعر', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            onPressed: () async {
              await _productsCollection.doc(id).update({
                'name': nameController.text,
                'price': double.tryParse(priceController.text) ?? 0,
              });
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('تحديث', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
