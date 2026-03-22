import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('pensioneBox');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simulatore Pensione INPS PRO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.poppinsTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController stipendioController = TextEditingController();
  final TextEditingController anniController = TextEditingController();
  final TextEditingController etaController = TextEditingController();
  final TextEditingController aumentoController = TextEditingController();
  final TextEditingController inflazioneController = TextEditingController();

  double pensioneNetta = 0;
  double pensioneLorda = 0;

  final Box<dynamic> box = Hive.box('pensioneBox');

  @override
  void initState() {
    super.initState();
    stipendioController.text = box.get('stipendio', defaultValue: '2000');
    anniController.text = box.get('anni', defaultValue: '35');
    etaController.text = box.get('eta', defaultValue: '67');
    aumentoController.text = box.get('aumento', defaultValue: '2');
    inflazioneController.text = box.get('inflazione', defaultValue: '1.5');
  }

  double getCoeffTrasformazione(int eta) {
    if (eta <= 57) return 4.204 / 100;
    if (eta == 58) return 4.308 / 100;
    if (eta == 59) return 4.419 / 100;
    if (eta == 60) return 4.536 / 100;
    if (eta == 61) return 4.661 / 100;
    if (eta == 62) return 4.795 / 100;
    if (eta == 63) return 4.936 / 100;
    if (eta == 64) return 5.088 / 100;
    if (eta == 65) return 5.250 / 100;
    if (eta == 66) return 5.423 / 100;
    if (eta == 67) return 5.608 / 100;
    if (eta == 68) return 5.808 / 100;
    if (eta == 69) return 6.024 / 100;
    if (eta == 70) return 6.258 / 100;
    return 6.510 / 100;
  }

  void calcola() {
    double stipendio = double.tryParse(stipendioController.text.trim()) ?? 0;
    int anni = int.tryParse(anniController.text.trim()) ?? 0;
    int eta = int.tryParse(etaController.text.trim()) ?? 67;
    double aumento = double.tryParse(aumentoController.text.trim()) ?? 0;
    double inflazione = double.tryParse(inflazioneController.text.trim()) ?? 0;

    if (stipendio <= 0 || anni <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci valori validi!')),
      );
      return;
    }

    box.put('stipendio', stipendioController.text);
    box.put('anni', anniController.text);
    box.put('eta', etaController.text);
    box.put('aumento', aumentoController.text);
    box.put('inflazione', inflazioneController.text);

    double montante = 0;
    double stipendioCorrente = stipendio;

    for (int anno = 1; anno <= anni; anno++) {
      stipendioCorrente *= (1 + inflazione / 100);
      montante += stipendioCorrente * 12 * 0.33;
      stipendioCorrente *= (1 + aumento / 100);
    }

    double coeff = getCoeffTrasformazione(eta);
    pensioneLorda = montante * coeff;

    double tasse = 0;
    if (pensioneLorda <= 28000) {
      tasse = pensioneLorda * 0.23;
    } else if (pensioneLorda <= 50000) {
      tasse = (28000 * 0.23) + ((pensioneLorda - 28000) * 0.35);
    } else {
      tasse = (28000 * 0.23) + (22000 * 0.35) + ((pensioneLorda - 50000) * 0.43);
    }

    pensioneNetta = (pensioneLorda - tasse) / 12;

    setState(() {});
  }

  Widget buildTextField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    stipendioController.dispose();
    anniController.dispose();
    etaController.dispose();
    aumentoController.dispose();
    inflazioneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulatore Pensione INPS PRO'),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 4,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: <Widget>[
                    Text('Inserisci i dati', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
                    buildTextField('Stipendio mensile (€)', stipendioController),
                    buildTextField('Anni contributi', anniController),
                    buildTextField('Età pensione', etaController),
                    buildTextField('Aumento stipendio annuo (%)', aumentoController),
                    buildTextField('Inflazione annua (%)', inflazioneController),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: calcola,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          backgroundColor: Colors.blueAccent,
                        ),
                        child: Text('Calcola', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 4,
              color: Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: <Widget>[
                    Text('Risultati', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    Text('Pensione lorda annua: €${pensioneLorda.toStringAsFixed(0)}',
                        style: GoogleFonts.poppins(fontSize: 18)),
                    const SizedBox(height: 10),
                    Text('Pensione netta mensile: €${pensioneNetta.toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green[800])),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}