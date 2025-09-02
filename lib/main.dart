import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:google_sign_in/google_sign_in.dart';
void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform,);
  runApp(MyApp());
  }

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool isDark = false;
  String?isAdmin;
  String?email;
  void toggleTheme() {
    setState(() => isDark = !isDark);
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: isDark ? ThemeData.dark() : ThemeData.light(),
      initialRoute:"/",
      onGenerateRoute:(settings){
        final data=settings.arguments as Map<String,dynamic>? ??{};
        if(data['role']!=null){
          isAdmin=data['role'];
        }
        if(settings.name=="/"){
          return MaterialPageRoute(
            builder:(_){
          return First(isDark:isDark,onThemeToggle:toggleTheme);
            }
          );
        }
        else if(settings.name=="/n"){
          return MaterialPageRoute(
            builder:(_){
              return HomeWithNav(isDark:isDark,onThemeToggle:toggleTheme,isAdmin:isAdmin,email:email);
            }
          );
        }
        return null;
      }
    );
  }
}
class First extends StatefulWidget {
  final bool isDark;
  final VoidCallback onThemeToggle;
  const First({super.key, required this.isDark, required this.onThemeToggle});

  @override
  State<First> createState() => _FirstState();
}
class FirstPage extends StatelessWidget{
  final bool isDark;
  final VoidCallback onThemeToggle;
  final dynamic name;
  const FirstPage({super.key, required this.isDark, required this.onThemeToggle,required this.name});
  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: Text("NewApp",style:TextStyle(color:isDark? Colors.blue:Colors.blue,)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Icon(isDark ? CupertinoIcons.sun_max : CupertinoIcons.moon),
          onPressed: onThemeToggle,
        ),
      ),
      body:Center(
        child:Container(
          child:Center(
            child:Column(
              children:[
                Text("Welcome ${name}")
              ]
            )
          )
        )
      )
    );
  }
}
class CalendarPage extends StatefulWidget {
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  CalendarFormat _format = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final Map<DateTime, List<String>> _milkProducts = {};
  DateTime _normalize(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  void _addMilkProduct(String product) {
    final day = _normalize(_selectedDay ?? _focusedDay);
    setState(() {
      _milkProducts.putIfAbsent(day, () => []);
      _milkProducts[day]!.add(product);
    });
  }

  List<String> _getProducts(DateTime day) {
    return _milkProducts[_normalize(day)] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Milk Calendar")),
      body: Column(
        children:[
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _format,
            selectedDayPredicate: (day) =>
                _selectedDay != null && _normalize(day) == _normalize(_selectedDay!),
            onDaySelected: (selected, focused) {
              setState(() {
                _selectedDay = selected;
                _focusedDay = focused;
              });
            },
            onFormatChanged: (format) => setState(() => _format = format),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              children: _getProducts(_selectedDay ?? _focusedDay)
                  .map((p) => ListTile(title: Text(p)))
                  .toList(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_selectedDay == null) return;
          showDialog(
            context: context,
            builder: (ctx) {
              final controller = TextEditingController();
              return AlertDialog(
                title: Text("Add Milk Product"),
                content: TextField(
                  controller: controller,
                  decoration: InputDecoration(hintText: "e.g. Butter, Cheese"),
                ),
                actions: [
                  TextButton(
                    child: Text("Cancel"),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                  TextButton(
                    child: Text("Add"),
                    onPressed: () {
                      if (controller.text.trim().isNotEmpty) {
                        _addMilkProduct(controller.text.trim());
                      }
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              );
            },
          );
        },
        child: Icon(Icons.add),
      ),
    );
  }
}

class ProductScreen extends StatefulWidget {
  final String email; 
  const ProductScreen({super.key, required this.email});
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}
class _ProductScreenState extends State<ProductScreen> {
  final TextEditingController brandCtrl = TextEditingController();
  final TextEditingController itemCtrl = TextEditingController();
  final TextEditingController categoryCtrl = TextEditingController();
  final TextEditingController prodDateCtrl = TextEditingController();
  final TextEditingController priceCtrl = TextEditingController();

  Future<void> addProduct() async {
    final userDoc =
        FirebaseFirestore.instance.collection('users').doc(widget.email);

    await userDoc.collection('products').add({
      "brandName": brandCtrl.text,
      "itemName": itemCtrl.text,
      "category": categoryCtrl.text,
      "productionDate": prodDateCtrl.text,
      "price": double.tryParse(priceCtrl.text) ?? 0,
      "imageUrl":
          "https://images.unsplash.com/photo-1582719478250-c89cae4dc85b", 
    });
  }
  void showAddProductDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text("Add New Product"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: brandCtrl,
                  decoration: const InputDecoration(labelText: "Brand Name"),
                ),
                TextField(
                  controller: itemCtrl,
                  decoration: const InputDecoration(labelText: "Item Name"),
                ),
                TextField(
                  controller: categoryCtrl,
                  decoration: const InputDecoration(labelText: "Category"),
                ),
                TextField(
                  controller: prodDateCtrl,
                  decoration: const InputDecoration(
                    labelText: "Production Date (YYYY-MM-DD)",
                  ),
                ),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Price"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                await addProduct();
                Navigator.pop(context);
                itemCtrl.clear();
                categoryCtrl.clear();
                prodDateCtrl.clear();
                priceCtrl.clear();
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }
  Stream<QuerySnapshot> getUserProducts() {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(widget.email)
        .collection('products')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Products"),
        backgroundColor: Colors.teal,
      ),
      body: StreamBuilder(
        stream: getUserProducts(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final products = snapshot.data!.docs;
          if (products.isEmpty) {
            return const Center(child: Text("No products yet!"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: products.length,
            itemBuilder: (context, index) {
              var data = products[index].data() as Map<String, dynamic>;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      data["imageUrl"] ?? "",
                      height: 50,
                      width: 50,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(data["itemName"] ?? "Unnamed"),
                  subtitle: Text("${data["brandName"]} • ${data["category"]}"),
                  trailing: Text(
                    "₹${data["price"]}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.deepOrange,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.teal,
        onPressed: showAddProductDialog,
        child: const Icon(Icons.add, size: 28, color: Colors.white),
      ),
    );
  }
}

class MilkProductCard extends StatelessWidget {
  final String brandName;
  final String itemName;
  final String category;
  final String productionDate;
  final double price;
  final String imageUrl;

  const MilkProductCard({
    super.key,
    required this.brandName,
    required this.itemName,
    required this.category,
    required this.productionDate,
    required this.price,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl,
                height: 90,
                width: 90,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brandName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  Text(
                    itemName,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Category: $category",
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                  Text(
                    "Production: $productionDate",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "₹${price.toStringAsFixed(0)}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepOrange,
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.shopping_cart, size: 16),
                  label: const Text("Add"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}

class HomeWithNav extends StatefulWidget {
  final bool isDark;
  final VoidCallback onThemeToggle;
  final String?email;
  final String?isAdmin;
  const HomeWithNav({super.key, required this.isDark, required this.onThemeToggle,required this.isAdmin,required this.email});

  @override
  State<HomeWithNav> createState() => _HomeWithNavState();
}

class _HomeWithNavState extends State<HomeWithNav> {
  late List<Widget> _pages;
  int _selectedIndex = 0;
 @override
void initState() {
  super.initState();
  _pages = [
    Center(child: ProductScreen(email:widget.email??' ')),
    Center(child:CalendarPage()),
    Center(child: Text("Chat")),
    Center(child: Text("Products")),
    Center(child: Text("Payments")),
  ];
}
  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("NewApp", style: TextStyle(color: widget.isDark ? Colors.blue : Colors.blue)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Icon(widget.isDark ? CupertinoIcons.sun_max : CupertinoIcons.moon),
          onPressed: widget.onThemeToggle,
        ),
        actions: [
    IconButton(
      icon: Icon(Icons.admin_panel_settings, color: Colors.blue),
      onPressed: () {
        
       
      },
    ),
  ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children:_pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Main"),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: "Calendar"),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: "Chat"),
          BottomNavigationBarItem(icon:Icon(Icons.shopping_bag),label:"Products"),
          BottomNavigationBarItem(icon:Icon(Icons.payment),label:"Payments"),
        ],
      ),
    );
  }
}

class _FirstState extends State<First> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  final CollectionReference users=FirebaseFirestore.instance.collection('USERS');
  final loginEmail = TextEditingController();
  final loginPassword = TextEditingController();
  final registerName = TextEditingController();
  final registerEmail = TextEditingController();
  final registerPassword = TextEditingController();
  late AnimationController _animController;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    );
    _anim = CurvedAnimation(parent: _animController, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _changeTab(int index) {
    setState(() {
      _selectedIndex = index;
      _animController.forward(from: 0);
    });
    HapticFeedback.selectionClick();
  }
  Future<UserCredential> signInWithGoogle() async {
  // Trigger the authentication flow
  final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

  // If the user cancels the login
  if (googleUser == null) {
    throw FirebaseAuthException(
      code: "ERROR_ABORTED_BY_USER",
      message: "Sign in aborted by user",
    );
  }

  // Obtain the auth details from the request
  final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

  // Create a new credential
  final credential = GoogleAuthProvider.credential(
    accessToken: googleAuth.accessToken,
    idToken: googleAuth.idToken,
  );

  // Once signed in, return the UserCredential
  return await FirebaseAuth.instance.signInWithCredential(credential);
}

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(24);
    return Scaffold(
      backgroundColor: widget.isDark ? Colors.black : Colors.grey[200],
      appBar: AppBar(
        title: Text("NewApp",style:TextStyle(color:widget.isDark? Colors.blue:Colors.blue,)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Icon(widget.isDark ? CupertinoIcons.sun_max : CupertinoIcons.moon),
          onPressed: widget.onThemeToggle,
        ),
        // actions: [
        //   Padding(
        //     padding: const EdgeInsets.only(right: 12),
        //     child: CupertinoSwitch(
        //       value: widget.isDark,
        //       onChanged: (val) => widget.onThemeToggle(),
        //     ),
        //   ),
        // ],
      ),
        body: Center(
  child: AnimatedSize(
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeInOutCubic,
    child: Container(
      width: 300,
      decoration: BoxDecoration(
        color: widget.isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.blue.withOpacity(0.17),
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            blurRadius: 20,
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(
          color: widget.isDark ? Colors.blueGrey : Colors.blueAccent,
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min, // shrink to fit
          children: [  
            CupertinoSegmentedControl<int>(
              children: {
                0: Text("Login", style: TextStyle(color: widget.isDark ? Colors.white : Colors.blue)),
                1: Text("Register", style: TextStyle(color: widget.isDark ? Colors.white : Colors.blue)),
              },
              borderColor: Colors.blue,
              pressedColor: Colors.blueAccent.withOpacity(0.1),
              selectedColor: Colors.blue.withOpacity(0.3),
              groupValue: _selectedIndex,
              onValueChanged: _changeTab,
            ),
            const SizedBox(height: 18),
            const SizedBox(width:30),
            // CupertinoButton(child:Icon(Icons.admin_panel_settings)),
            FadeTransition(
              opacity: _anim,
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  _buildLoginForm(),
                  _buildRegisterForm(),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  ),
)
    );
  }

Widget _buildLoginForm() {
  // final datname;
    return Column(
      children: [
        CupertinoButton(
  padding: EdgeInsets.zero,
  onPressed: () async {
    try {
      final userCredential = await signInWithGoogle();
      final user = userCredential.user;

      // Check Firestore for role info
      final snapshot = await users.where('EMAIL', isEqualTo: user?.email).get();

      String role = "NORMAL";
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data() as Map<String, dynamic>;
        role = data['ROLE'] ?? "NORMAL";
      } else {
        // If new user, save to Firestore
        await users.add({
          'EMAIL': user?.email,
          'NAME': user?.displayName ?? "No Name",
          'ROLE': "NORMAL", // default role
        });
      }

      Navigator.pushNamed(context, "/n", arguments: {"role": role});
    } on FirebaseAuthException catch (e) {
      showCupertinoDialog(
        context: context,
        builder: (_) => CupertinoAlertDialog(
          title: Text("Google Sign-In Failed"),
          content: Text(e.message ?? "Unknown error"),
          actions: [
            CupertinoDialogAction(
              child: Text("Ok"),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
    }
  },
  child: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Image.asset(
        "assets/google_logo.png",
        height: 24,
      ),
      SizedBox(width: 8),
      Text("Sign in with Google"),
    ],
  ),
)
,
        CupertinoTextField(
          controller: loginEmail,
          placeholder: "Enter Your Email",
          style:TextStyle(color:widget.isDark?Colors.white:Colors.black)
        ),
        SizedBox(height: 12),
        CupertinoTextField(
          controller: loginPassword,
          placeholder: "Enter Your Password",
          style:TextStyle(color:widget.isDark?Colors.white:Colors.black)
        ),
        SizedBox(height: 22),
        CupertinoButton.filled(
          borderRadius: BorderRadius.circular(16),
          child: Text("Submit"),
          onPressed: () async{
            try{
            dynamic data=await FirebaseAuth.instance.signInWithEmailAndPassword(email:loginEmail.text.trim(),password:loginPassword.text.trim());
            final datname=await users.where('EMAIL',isEqualTo:loginEmail.text).get();
            final dd=await datname.docs.first.data() as Map<String,dynamic>;
            final ddata=await dd['NAME']??' ';
            final ddemail=await dd['EMAIL']??' ';
            final ddrole=await dd['ROLE']??' ';
            showCupertinoDialog(
              context: context,
              builder: (ctx) => CupertinoAlertDialog(
                content: Text("Welcome ${ddrole}"),
                actions: [
                  CupertinoDialogAction(
                    child: Text("Ok"),
                    onPressed: (){ 
                      Navigator.of(context).pop();
                      loginEmail.clear();
                      loginPassword.clear();
                    }
                  )
                  
                ],
              ),
            );
            Navigator.pushNamed(context,"/n",arguments:{"role":ddrole,"email":ddemail});
            }
            on FirebaseAuthException catch(e){showCupertinoDialog(
              context: context,
              builder: (ctx) => CupertinoAlertDialog(
                content: Text(e.message ?? "Unknown error occurred"),
                actions: [
                  CupertinoDialogAction(
                    child: Text("Ok"),
                    onPressed: (){ 
                      Navigator.of(context).pop();
                      loginEmail.clear();
                      loginPassword.clear();
                    }
                  )
                  
                ],
              ),
            );}
          },
        ),
      ],
    );
  }

Widget _buildRegisterForm() {
    return Column(
      children: [
        CupertinoTextField(
          controller: registerName,
          placeholder: "Enter Your Username",
          style:TextStyle(color:widget.isDark?Colors.white:Colors.black)
        ),
        SizedBox(height: 12),
        CupertinoTextField(
          controller: registerEmail,
          placeholder: "Enter Your Email",
          style:TextStyle(color:widget.isDark?Colors.white:Colors.black)
        ),
        SizedBox(height: 12),
        CupertinoTextField(
          controller: registerPassword,
          placeholder: "Enter Your Password",
          style:TextStyle(color:widget.isDark?Colors.white:Colors.black),
          obscureText: true,
        ),
        SizedBox(height: 12),
        CupertinoButton(
          borderRadius: BorderRadius.circular(16),
          color:const Color.fromARGB(255, 35, 61, 82),
          child: Text("Register",style:TextStyle(color:Colors.white)),
          onPressed: () async {
  try {
    final QuerySnapshot result = await FirebaseFirestore.instance
      .collection('USERS')
      .where('EMAIL', isEqualTo: registerEmail.text)
      .get();

  final List<DocumentSnapshot> documents = result.docs;

  if (documents.isNotEmpty){
    showCupertinoDialog(
      context:context,
      builder:(_){
       return CupertinoAlertDialog(
          title:Text("Error"),
          content:Text("User with this Email Already Exists"),
          actions:[
            CupertinoDialogAction(
              child:
              Text("OK"),
              onPressed:(){
                Navigator.of(context).pop();
              }
            )
          ]
        );
      },
    );
  } else {
     await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: registerEmail.text.trim(),
      password: registerPassword.text.trim(),
    );
    await users.add({"EMAIL":registerEmail.text.trim(),"NAME":registerName.text,"ROLE":"NORMAL"});
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: Icon(CupertinoIcons.check_mark_circled, color: Colors.blue),
        content: Text('Registered successfully'),
        actions: [
          CupertinoDialogAction(
            child: Text("OK"),
            onPressed: () {
              Navigator.of(context).pop();
              registerName.clear();
              registerEmail.clear();
              registerPassword.clear();
            },
          ),
        ],
      ),
    );
  }
  } on FirebaseAuthException catch (e) {
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: Text("Registration Failed"),
        content: Text(e.message ?? "Unknown error"),
        actions: [
          CupertinoDialogAction(
            child: Text("OK"),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
},
        ),
      ],
    );
  }
}
