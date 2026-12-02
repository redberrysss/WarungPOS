import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyDIvOR5e168qG7YJBs6oKY2DShtOr7c06s',
  authDomain: 'khairul-portfolio-apps.firebaseapp.com',
  projectId: 'khairul-portfolio-apps',
  storageBucket: 'khairul-portfolio-apps.firebasestorage.app',
  messagingSenderId: '1051465148349',
  appId: '1:1051465148349:web:9b3c39dd3b78b59a5014d4',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const WarungApp());
}

const seedProducts = [
  {'name': 'Nasi Lemak', 'price': 3.5, 'stock': 40, 'category': 'Makanan'},
  {'name': 'Kuih Lapis', 'price': 1.2, 'stock': 60, 'category': 'Kuih'},
  {'name': 'Teh Tarik', 'price': 2.0, 'stock': 80, 'category': 'Minuman'},
  {'name': 'Roti Canai', 'price': 1.5, 'stock': 50, 'category': 'Makanan'},
  {'name': 'Air Kelapa', 'price': 4.0, 'stock': 18, 'category': 'Minuman'},
  {'name': 'Karipap', 'price': 1.0, 'stock': 8, 'category': 'Kuih'},
];

class WarungApp extends StatelessWidget {
  const WarungApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Warung POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xff2f6b3a),
        scaffoldBackgroundColor: const Color(0xfff6f4ee),
      ),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    _seedIfEmpty();
  }

  Future<void> _seedIfEmpty() async {
    final col = FirebaseFirestore.instance.collection('warung_products');
    final snap = await col.limit(1).get();
    if (snap.docs.isEmpty) {
      final batch = FirebaseFirestore.instance.batch();
      for (final p in seedProducts) {
        batch.set(col.doc(), p);
      }
      await batch.commit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardPage(),
      const PosPage(),
      const ProductsPage(),
    ];
    return Scaffold(
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Papan pemuka',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            label: 'Jual',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Produk',
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final start = DateTime.now();
    final startOfDay = DateTime(start.year, start.month, start.day);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db
          .collection('warung_sales')
          .where('at', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .snapshots(),
      builder: (context, salesSnap) {
        final sales = salesSnap.data?.docs ?? [];
        final total = sales.fold<double>(
          0,
          (sum, d) => sum + ((d.data()['total'] as num?)?.toDouble() ?? 0),
        );
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('warung_products').snapshots(),
          builder: (context, prodSnap) {
            final products = prodSnap.data?.docs ?? [];
            final low = products
                .where((d) => ((d.data()['stock'] as num?) ?? 0) < 10)
                .toList();
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  DateFormat('EEEE, d MMMM').format(DateTime.now()),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Warung POS',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 20),
                Card(
                  color: Theme.of(context).colorScheme.primary,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Jualan hari ini',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'RM ${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${sales.length} pesanan direkodkan',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'Produk',
                        value: '${products.length}',
                        icon: Icons.inventory_2_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Stat(
                        label: 'Stok rendah',
                        value: '${low.length}',
                        icon: Icons.warning_amber_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Stok perlu perhatian',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (low.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Semua stok dalam keadaan baik.'),
                  )
                else
                  ...low.map(
                    (d) => ListTile(
                      leading: const Icon(Icons.warning_amber_rounded),
                      title: Text(d.data()['name'] ?? 'Produk'),
                      trailing: Text('${d.data()['stock']} unit'),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            Text(label, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

class PosPage extends StatelessWidget {
  const PosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('warung_products')
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return _PosBody(products: docs);
      },
    );
  }
}

class _PosBody extends StatefulWidget {
  const _PosBody({required this.products});

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> products;

  @override
  State<_PosBody> createState() => _PosBodyState();
}

class _PosBodyState extends State<_PosBody> {
  final Map<String, int> cart = {};

  double get total {
    var sum = 0.0;
    for (final p in widget.products) {
      final qty = cart[p.id] ?? 0;
      sum += ((p.data()['price'] as num?)?.toDouble() ?? 0) * qty;
    }
    return sum;
  }

  Future<void> checkout() async {
    if (cart.isEmpty) return;
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    final items = <Map<String, dynamic>>[];
    for (final p in widget.products) {
      final qty = cart[p.id] ?? 0;
      if (qty == 0) continue;
      final data = p.data();
      items.add({
        'name': data['name'],
        'qty': qty,
        'price': data['price'],
      });
      batch.update(p.reference, {
        'stock': ((data['stock'] as num?) ?? 0) - qty,
      });
    }
    batch.set(db.collection('warung_sales').doc(), {
      'items': items,
      'total': total,
      'at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    if (!mounted) return;
    setState(cart.clear);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Jualan RM ${total.toStringAsFixed(2)} disimpan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = cart.values.fold<int>(0, (a, b) => a + b);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Jual',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                ),
              ),
              Text('$count item'),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
            ),
            itemCount: widget.products.length,
            itemBuilder: (context, i) {
              final p = widget.products[i];
              final d = p.data();
              final qty = cart[p.id] ?? 0;
              final stock = (d['stock'] as num?)?.toInt() ?? 0;
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: stock <= qty
                      ? null
                      : () => setState(() => cart[p.id] = qty + 1),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d['category'] ?? '',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          d['name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        Text('RM ${(d['price'] as num).toStringAsFixed(2)}'),
                        Text(
                          'Stok $stock',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                        if (qty > 0)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Chip(label: Text('x$qty')),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: const Border(top: BorderSide(color: Color(0x22000000))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Jumlah', style: TextStyle(fontSize: 12)),
                    Text(
                      'RM ${total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: cart.isEmpty ? null : checkout,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Bayar'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ProductsPage extends StatelessWidget {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('warung_products')
          .orderBy('name')
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showProductDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Produk'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            children: [
              const Text(
                'Produk',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ...docs.map(
                (d) => Card(
                  child: ListTile(
                    title: Text(d.data()['name'] ?? ''),
                    subtitle: Text(
                      '${d.data()['category'] ?? ''} · RM ${(d.data()['price'] as num).toStringAsFixed(2)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${d.data()['stock']}'),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              showProductDialog(context, doc: d),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> showProductDialog(
  BuildContext context, {
  QueryDocumentSnapshot<Map<String, dynamic>>? doc,
}) async {
  final name = TextEditingController(text: doc?.data()['name'] ?? '');
  final price = TextEditingController(
    text: doc == null ? '' : '${doc.data()['price']}',
  );
  final stock = TextEditingController(
    text: doc == null ? '' : '${doc.data()['stock']}',
  );
  final category = TextEditingController(
    text: doc?.data()['category'] ?? 'Makanan',
  );
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(doc == null ? 'Produk baharu' : 'Edit produk'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nama'),
            ),
            TextField(
              controller: price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Harga (RM)'),
            ),
            TextField(
              controller: stock,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Stok'),
            ),
            TextField(
              controller: category,
              decoration: const InputDecoration(labelText: 'Kategori'),
            ),
          ],
        ),
      ),
      actions: [
        if (doc != null)
          TextButton(
            onPressed: () async {
              await doc.reference.delete();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Padam', style: TextStyle(color: Colors.red)),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () async {
            final data = {
              'name': name.text.trim(),
              'price': double.tryParse(price.text) ?? 0,
              'stock': int.tryParse(stock.text) ?? 0,
              'category': category.text.trim(),
            };
            if (data['name'] == '') return;
            final col = FirebaseFirestore.instance.collection('warung_products');
            if (doc == null) {
              await col.add(data);
            } else {
              await doc.reference.update(data);
            }
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}
