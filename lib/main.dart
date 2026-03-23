import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:math';

void main() {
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
  final TextEditingController stipendioController =
      TextEditingController(text: '2000');
  final TextEditingController anniController =
      TextEditingController(text: '40');
  final TextEditingController etaController =
      TextEditingController(text: '62');

  double pensioneNettaNominale = 0;
  double pensioneNettaReale = 0;

  late AnimationController _nettaController;
  late Animation<double> _nettaAnim;

  final NumberFormat formatter =
      NumberFormat.currency(locale: 'it_IT', symbol: '€', decimalDigits: 2);

  // Coefficienti aggiornati definitivi
  final Map<int, double> coeffMap = <int, double>{
    57: 0.04204,
    58: 0.04308,
    59: 0.04419,
    60: 0.04536,
    61: 0.04661,
    62: 0.04795,
    63: 0.04936,
    64: 0.05088,
    65: 0.05250,
    66: 0.05423,
    67: 0.05608,
    68: 0.05808,
    69: 0.06024,
    70: 0.06258,
  };

  @override
  void initState() {
    super.initState();
    _nettaController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _nettaAnim = Tween<double>(begin: 0, end: pensioneNettaReale)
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
        (coeffSuperiore - coeffInferiore) * (eta - etaInferiore) /
            (etaSuperiore - etaInferiore);
  }

  void calcola() {
    double stipendio = double.tryParse(stipendioController.text.trim()) ?? -1;
    int anni = int.tryParse(anniController.text.trim()) ?? -1;
    int eta = int.tryParse(etaController.text.trim()) ?? -1;

    if (stipendio <= 0 || anni <= 0 || eta < 55 || eta > 75) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci valori validi per tutti i campi.')),
      );
      return;
    }

    const double aliquotaContributiva = 0.33;
    const double rendimentoINPS = 0.015;
    const double inflazioneAnnua = 0.02;

    double montante = 0;

    // Montante accumulato con stipendio fisso
    for (int anno = 1; anno <= anni; anno++) {
      double contributiAnnuali = stipendio * 12 * aliquotaContributiva;
      montante = (montante + contributiAnnuali) * (1 + rendimentoINPS);
    }

    double coeff = getCoeffInterpolato(eta);
    if (eta < 62) {
      coeff *= 1 - 0.025 * (62 - eta);
    }

    double pensioneLordaAnnua = montante * coeff;

    // Calcolo tasse progressive
    double tasse = 0;
    if (pensioneLordaAnnua <= 28000) {
      tasse = pensioneLordaAnnua * 0.23;
    } else if (pensioneLordaAnnua <= 50000) {
      tasse = (28000 * 0.23) + ((pensioneLordaAnnua - 28000) * 0.35);
    } else {
      tasse = (28000 * 0.23) + (22000 * 0.35) + ((pensioneLordaAnnua - 50000) * 0.43);
    }

    pensioneNettaNominale = (pensioneLordaAnnua - tasse) / 12;
    pensioneNettaReale = pensioneNettaNominale / pow(1 + inflazioneAnnua, anni);

    final double startValue = _nettaAnim.value;
    _nettaAnim = Tween<double>(begin: startValue, end: pensioneNettaReale)
        .animate(CurvedAnimation(parent: _nettaController, curve: Curves.easeOut));

    _nettaController.reset();
    _nettaController.forward();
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
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    stipendioController.dispose();
    anniController.dispose();
    etaController.dispose();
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
                    buildTextField('Stipendio mensile (€)', stipendioController),
                    buildTextField('Anni contributi', anniController),
                    buildTextField('Età pensione', etaController),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: calcola,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Pensione netta',
                        style: GoogleFonts.montserrat(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    AnimatedBuilder(
                      animation: _nettaAnim,
                      builder: (BuildContext context, Widget? child) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Nominale: ${formatter.format(pensioneNettaNominale)} €/mese',
                              style: GoogleFonts.montserrat(
                                  fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green[700]),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Reale (potere d’acquisto odierno): ${formatter.format(pensioneNettaReale)} €/mese',
                              style: GoogleFonts.montserrat(
                                  fontSize: 20, fontWeight: FontWeight.w600, color: Colors.blue[800]),
                            ),
                          ],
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