import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

void main() async {
  debugPrint = (String? message, {int? wrapWidth}) {}; // Disabilita print
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox<String>('pensioneBox');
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
        textTheme: GoogleFonts.montserratTextTheme(),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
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

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final TextEditingController stipendioController = TextEditingController();
  final TextEditingController anniController = TextEditingController();
  final TextEditingController etaController = TextEditingController();
  final TextEditingController aumentoController = TextEditingController();
  final TextEditingController inflazioneController = TextEditingController();
  final TextEditingController percentualeController = TextEditingController();

  double pensioneNetta = 0;
  double pensioneLorda = 0;

  late AnimationController _nettaController;
  late Animation<double> _nettaAnim;

  final Box<String> box = Hive.box<String>('pensioneBox');
  final NumberFormat formatter =
      NumberFormat.currency(locale: 'it_IT', symbol: '€', decimalDigits: 2);

  final Map<int, double> coeffMap = <int, double>{
    57: 4.204 / 100,
    58: 4.308 / 100,
    59: 4.419 / 100,
    60: 4.536 / 100,
    61: 4.661 / 100,
    62: 4.795 / 100,
    63: 4.936 / 100,
    64: 5.088 / 100,
    65: 5.25 / 100,
    66: 5.423 / 100,
    67: 5.608 / 100,
    68: 5.808 / 100,
    69: 6.024 / 100,
    70: 6.258 / 100,
  };

  @override
  void initState() {
    super.initState();
    stipendioController.text = box.get('stipendio', defaultValue: '2000')!;
    anniController.text = box.get('anni', defaultValue: '35')!;
    etaController.text = box.get('eta', defaultValue: '67')!;
    aumentoController.text = box.get('aumento', defaultValue: '2')!;
    inflazioneController.text = box.get('inflazione', defaultValue: '1.5')!;
    percentualeController.text = box.get('percentuale', defaultValue: '100')!;

    _nettaController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _nettaAnim = Tween<double>(begin: 0, end: pensioneNetta)
        .animate(_nettaController);
  }

  double getCoeffInterpolato(int eta) {
    if (coeffMap.containsKey(eta)) return coeffMap[eta]!;

    List<int> etaList = coeffMap.keys.toList()..sort();
    int minEta = etaList.first;
    int maxEta = etaList.last;

    if (eta < minEta) return coeffMap[minEta]!;
    if (eta > maxEta) return coeffMap[maxEta]!;

    int etaInferiore = etaList.where((int e) => e < eta).last;
    int etaSuperiore = etaList.where((int e) => e > eta).first;
    double coeffInferiore = coeffMap[etaInferiore]!;
    double coeffSuperiore = coeffMap[etaSuperiore]!;

    return coeffInferiore +
        (coeffSuperiore - coeffInferiore) * (eta - etaInferiore) / (etaSuperiore - etaInferiore);
  }

  void calcola() {
    double stipendio = double.tryParse(stipendioController.text.trim()) ?? -1;
    int anni = int.tryParse(anniController.text.trim()) ?? -1;
    int eta = int.tryParse(etaController.text.trim()) ?? -1;
    double aumento = double.tryParse(aumentoController.text.trim()) ?? -1;
    double inflazione = double.tryParse(inflazioneController.text.trim()) ?? -1;
    double percentualeLavoro = double.tryParse(percentualeController.text.trim()) ?? 100;

    if (stipendio <= 0 ||
        anni <= 0 ||
        eta < 50 ||
        eta > 75 ||
        aumento < 0 ||
        inflazione < 0 ||
        percentualeLavoro <= 0 ||
        percentualeLavoro > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci valori validi per tutti i campi.')),
      );
      return;
    }

    // Salva dati su Hive
    box.put('stipendio', stipendioController.text);
    box.put('anni', anniController.text);
    box.put('eta', etaController.text);
    box.put('aumento', aumentoController.text);
    box.put('inflazione', inflazioneController.text);
    box.put('percentuale', percentualeController.text);

    // Calcolo montante contributivo
    double montante = 0;
    double stipendioCorrente = stipendio;

    for (int anno = 1; anno <= anni; anno++) {
      stipendioCorrente *= (1 + aumento / 100);
      stipendioCorrente *= (1 + inflazione / 100);
      montante += stipendioCorrente * (percentualeLavoro / 100) * 12 * 0.33;
    }

    // Calcolo pensione lorda
    double coeff = getCoeffInterpolato(eta);
    pensioneLorda = montante * coeff;

    // Calcolo tasse IRPEF annue
    double tasse = 0;
    if (pensioneLorda <= 28000) {
      tasse = pensioneLorda * 0.23;
    } else if (pensioneLorda <= 50000) {
      tasse = (28000 * 0.23) + ((pensioneLorda - 28000) * 0.35);
    } else {
      tasse = (28000 * 0.23) + (22000 * 0.35) + ((pensioneLorda - 50000) * 0.43);
    }

    double nuovaPensioneNetta = (pensioneLorda - tasse) / 12;

    final double startValue = _nettaAnim.value;
    _nettaAnim = Tween<double>(begin: startValue, end: nuovaPensioneNetta)
        .animate(CurvedAnimation(parent: _nettaController, curve: Curves.easeOut));

    pensioneNetta = nuovaPensioneNetta;
    _nettaController.reset();
    _nettaController.forward();
    setState(() {});
  }

  Widget buildTextField(String label, TextEditingController controller,
      {String? suffix}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
          suffixText: suffix,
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
    percentualeController.dispose();
    _nettaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LinearGradient cardGradient = const LinearGradient(
      colors: <Color>[Color(0xFFB2EBF2), Color(0xFF80DEEA)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulatore Pensione INPS PRO'),
        centerTitle: true,
        backgroundColor: Colors.teal[400],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: <Widget>[
                    Text('Inserisci i tuoi dati',
                        style: GoogleFonts.montserrat(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    buildTextField('Stipendio mensile', stipendioController, suffix: '€'),
                    buildTextField('Anni contributi', anniController),
                    buildTextField('Età pensione', etaController),
                    buildTextField('Aumento stipendio annuo', aumentoController, suffix: '%'),
                    buildTextField('Inflazione annua', inflazioneController, suffix: '%'),
                    buildTextField('Percentuale lavoro', percentualeController, suffix: '%'),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: calcola,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                          backgroundColor: Colors.teal[400],
                          elevation: 5,
                        ),
                        child: Text('Calcola',
                            style: GoogleFonts.montserrat(
                                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              elevation: 8,
              child: Container(
                decoration: BoxDecoration(
                  gradient: cardGradient,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0,4))
                  ],
                ),
                padding: const EdgeInsets.all(25),
                child: Column(
                  children: <Widget>[
                    Text('Risultati',
                        style: GoogleFonts.montserrat(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    Text('Pensione lorda annua: ${formatter.format(pensioneLorda)}',
                        style: GoogleFonts.montserrat(
                            fontSize: 20, fontWeight: FontWeight.w600, color: Colors.blue[800])),
                    const SizedBox(height: 10),
                    AnimatedBuilder(
                      animation: _nettaAnim,
                      builder: (BuildContext context, Widget? child) {
                        return Text(
                          'Pensione netta mensile: ${formatter.format(_nettaAnim.value)}',
                          style: GoogleFonts.montserrat(
                              fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green[700]),
                        );
                      },
                    ),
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