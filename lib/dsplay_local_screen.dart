import 'package:flutter/material.dart';

class DisplayLocalScreen extends StatelessWidget {
  final List<Map<String, dynamic>> products;

  const DisplayLocalScreen({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('عرض بدون إنترنت'),
        backgroundColor: const Color.fromARGB(255, 16, 146, 83),
        centerTitle: true,
      ),
      body: ListView.builder(
        itemCount: products.length,
        itemBuilder: (context, index) {
          var p = products[index];

          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: ListTile(
              title: Text(p['name']),
              subtitle: Text('السعر: ${p['price']} \$'),
            ),
          );
        },
      ),
    );
  }
}
