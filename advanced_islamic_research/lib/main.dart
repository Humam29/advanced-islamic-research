import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'pdf_module.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final root = await getDatabasesPath();
  final db = await openDatabase(p.join(root, 'airs.db'), version: 2,
    onCreate: (d, v) async {
      await d.execute('CREATE TABLE books(id INTEGER PRIMARY KEY AUTOINCREMENT,title TEXT NOT NULL,author TEXT NOT NULL DEFAULT \'\')');
      await d.execute('CREATE TABLE pdf_documents(id INTEGER PRIMARY KEY AUTOINCREMENT,title TEXT NOT NULL,path TEXT NOT NULL,last_page INTEGER NOT NULL DEFAULT 1)');
      await d.execute('CREATE TABLE pdf_bookmarks(id INTEGER PRIMARY KEY AUTOINCREMENT,document_id INTEGER NOT NULL,page INTEGER NOT NULL,UNIQUE(document_id,page))');
    },
    onUpgrade: (d, old, v) async {
      if (old < 2) {
        await d.execute('CREATE TABLE pdf_documents(id INTEGER PRIMARY KEY AUTOINCREMENT,title TEXT NOT NULL,path TEXT NOT NULL,last_page INTEGER NOT NULL DEFAULT 1)');
        await d.execute('CREATE TABLE pdf_bookmarks(id INTEGER PRIMARY KEY AUTOINCREMENT,document_id INTEGER NOT NULL,page INTEGER NOT NULL,UNIQUE(document_id,page))');
      }
    });
  PdfStore.attach(db);
  runApp(const AIRSApp());
}
const navy=Color(0xFF244968);
class AIRSApp extends StatelessWidget {
 const AIRSApp({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'Advanced Islamic Research',theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:navy),scaffoldBackgroundColor:const Color(0xFFF5F6F8)),home:const Home());
}
class Home extends StatefulWidget {const Home({super.key});@override State<Home> createState()=>_HomeState();}
class _HomeState extends State<Home>{
 int tab=0;
 @override Widget build(BuildContext context)=>Scaffold(
 appBar:AppBar(title:Text(['Research Workspace','Pustaka','Pencarian','Penelitian','Setelan'][tab]),actions:[if(tab==1)IconButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const PdfShelfPage())),icon:const Icon(Icons.picture_as_pdf_outlined))]),
 body:IndexedStack(index:tab,children:[_Dashboard(),_Books(),_Search(),_Notes(),_Settings()]),
 bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'Beranda'),NavigationDestination(icon:Icon(Icons.menu_book_outlined),label:'Pustaka'),NavigationDestination(icon:Icon(Icons.search),label:'Cari'),NavigationDestination(icon:Icon(Icons.science_outlined),label:'Simpan'),NavigationDestination(icon:Icon(Icons.tune),label:'Setelan')]));
}
class _Dashboard extends StatelessWidget { @override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(16),children:[Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(12)),child:const Text('ISLAMIC RESEARCH SYSTEM\nResearch Workspace\nLibrary · Sources · Notes · Analysis',style:TextStyle(color:Colors.white,height:1.8))),const SizedBox(height:18),const Text('OFFLINE-FIRST · LOCAL DATABASE'),const SizedBox(height:8),const Text('Pustaka kitab, dokumen PDF, catatan, dan penelitian tersimpan pada perangkat.')]);}
class _Books extends StatefulWidget { @override State<_Books> createState()=>_BooksState();}
class _BooksState extends State<_Books>{
 Future<void> add()async{final t=TextEditingController(),a=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Tambah Kitab'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:t,decoration:const InputDecoration(labelText:'Nama kitab')),TextField(controller:a,decoration:const InputDecoration(labelText:'Pengarang'))]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Simpan'))]));if(ok==true&&t.text.trim().isNotEmpty){await PdfStore.db.insert('books',{'title':t.text.trim(),'author':a.text.trim()});setState((){});}t.dispose();a.dispose();}
 @override
 Widget build(BuildContext c) => FutureBuilder<List<Map<String, Object?>>>(
   future: PdfStore.db.query('books', orderBy: 'id DESC'),
   builder: (c, s) {
     final books = s.data ?? <Map<String, Object?>>[];
     return Column(children: [
       Padding(
         padding: const EdgeInsets.all(12),
         child: Row(children: [
           Text('${books.length} RECORDS'),
           const Spacer(),
           FilledButton.icon(
             onPressed: add,
             icon: const Icon(Icons.add),
             label: const Text('Tambah'),
           ),
         ]),
       ),
       Expanded(
         child: ListView(
           children: books.map((b) => Card(
             child: ListTile(
               leading: const Icon(Icons.menu_book, color: navy),
               title: Text(b['title'] as String),
               subtitle: Text(b['author'] as String),
             ),
           )).toList(),
         ),
       ),
     ]);
   },
 );
}
class _Search extends StatelessWidget {@override Widget build(BuildContext c)=>const Center(child:Text('Pencarian koleksi lokal'));}
class _Notes extends StatelessWidget {@override Widget build(BuildContext c)=>const Center(child:Text('Ruang catatan penelitian'));}
class _Settings extends StatelessWidget {@override Widget build(BuildContext c)=>const Center(child:Text('AIRS · Offline-first · SQLite'));}
