// import 'package:english_words/english_words.dart';
// import 'dart:nativewrappers/_internal/vm/lib/ffi_native_type_patch.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// import 'package:intl/intl.dart'; // for formatting the date
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
// import 'dart:io';
// import 'package:path_provider/path_provider.dart';


void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MyAppState(),
      child: MaterialApp(
        title: 'Namer App',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        ),
        home: MyHomePage(),
      ),
    );
  }
}

class MyAppState extends ChangeNotifier {
  List<Prediction> listPredictions = [];
  void addPrediction(Prediction p) {
    listPredictions.add(p);
    notifyListeners();
    }

  void updatePrediction(Prediction oldPred, Prediction newPred) {
    final index = listPredictions.indexOf(oldPred);
    if (index != -1) {
      listPredictions[index] = newPred;
      savePredictionsToFile();
      notifyListeners();
    }
  }
  void setAnswer(Prediction p, bool answer) {
    final index = listPredictions.indexOf(p);
    if (index != -1) {
      listPredictions[index].answer = answer;
      notifyListeners();
    }  
  }


  MyAppState() {
    loadPredictionsFromFile();
  }
  Future<void> loadPredictionsFromFile() async {
    try {final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/predictions.json');

      if (await file.exists()) 
          {final jsonString = await file.readAsString();
          final decoded = jsonDecode(jsonString) as List<dynamic>;

          listPredictions = decoded
              .map((json) => Prediction.fromJson(json as Map<String, dynamic>))
              .toList();}}
    catch (e){
      // Log or handle the error (e.g. invalid JSON format)
      print('Error loading predictions: $e');
      listPredictions = [];
      }
  }  


  Future<void> savePredictionsToFile() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/predictions.json');

    final jsonList = listPredictions.map((p) => p.toJson()).toList();
    final jsonString = jsonEncode(jsonList);

    await file.writeAsString(jsonString);
  }  
}


// ...

class MyHomePage extends StatefulWidget {
  
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  var selectedIndex = 0;     // ← Add this property.

  @override
  Widget build(BuildContext context) {
    Widget page;
    final appState = context.watch<MyAppState>();
    switch (selectedIndex) {
      case 0:
        page = AddPredictionPanel(appState:appState);
        break;
      case 1:
        page = AnswerPanel();
        break;
      default:
        throw UnimplementedError('no widget for $selectedIndex');
    }

    return LayoutBuilder(
      builder: (context,constraints) {
        return Scaffold(
          body: Row(
            children: [
              SafeArea(
                child: NavigationRail(
                  extended: constraints.maxWidth >= 600,  // ← Here.
                  destinations: [
                    NavigationRailDestination(
                      icon: Icon(Icons.question_answer_rounded),
                      label: Text('Questions'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.checklist_rounded),
                      label: Text('Answers'),
                    ),
                  ],
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (value) {
                    setState(() {
                      selectedIndex = value;
                    });
        
                  },
                ),
              ),
              Expanded(
                child: Container(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: page,
                ),
              ),
            ],
          ),
        );
      }
    );
  }
}


class Prediction {
  String question;
  double confidence; // from 0 to 1
  DateTime dueDate;
  bool? answer; // null means answer not set yet
  List<String>? tags;
  final DateTime creationTime;

  Prediction({
    required this.question,
    required this.confidence,
    required this.dueDate,
    this.answer,
    List<String>? tags,
    DateTime? creationTime,
    }): tags = tags?? [],
        creationTime = creationTime?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'question': question,
        'confidence': confidence,
        'dueDate': dueDate.toIso8601String(),
        'answer': answer,
        'tags': tags,
        'creationTime': creationTime.toIso8601String(),
      };

  factory Prediction.fromJson(Map<String, dynamic> json) => Prediction(
        question: json['question'],
        confidence: json['confidence'],
        dueDate: DateTime.parse(json['dueDate']),
        answer: json['answer'],
        tags: json.containsKey('tags')
            ? List<String>.from(json['tags'])
            : [],
        creationTime: DateTime.parse(json['creationTime']),
      );
}


class AddPredictionPanel extends StatelessWidget {
  final MyAppState appState;
  const AddPredictionPanel({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return PredictionForm(
      onSubmit: (prediction) {
        appState.addPrediction(prediction);
      },
    );
  }
}


class PredictionForm extends StatefulWidget{
  final Prediction? initialPrediction; // null = adding, not null = editing
  final void Function(Prediction) onSubmit; // callback with result
  final bool withAnswer; // new parameter

  const PredictionForm({
    super.key,
    this.initialPrediction,
    required this.onSubmit,
    this.withAnswer = false, // default value
  });

    @override
  State<PredictionForm> createState() => _PredictionFormState();
}


class _PredictionFormState extends State<PredictionForm> {
  late TextEditingController questionController;
  late  TextEditingController tagController;
  
  DateTime? dueDate;
  bool? answer;
  List<String> tags = [];
  double confidence = .5;


  @override
  void initState() {
    super.initState();
    final initial = widget.initialPrediction;
    questionController = TextEditingController(text: initial?.question ?? '');
    confidence = initial?.confidence ?? .5;
    // confidenceController =
    //     TextEditingController(text: initial?.confidence.toString() ?? '');
    tagController = TextEditingController();
    dueDate = initial?.dueDate;
    answer = initial?.answer;
    tags = List<String>.from(initial?.tags ?? []);
  }


  @override
  void dispose() {
    questionController.dispose();
    // confidenceController.dispose();
    super.dispose();
  }


  void _submit() {
    // final confidence = double.tryParse(confidenceController.text) ?? 0.5;
    final prediction = Prediction(
      question: questionController.text,
      confidence: confidence,
      dueDate: dueDate ?? DateTime.now(),
      answer: answer,
      tags: tags,
    );
    questionController.clear();
    confidence = 0.5;
    dueDate = null;
    tags.clear();
    setState(() {});
    widget.onSubmit(prediction);
  }
 @override
  Widget build(BuildContext context) {
    bool isEnabled =
      questionController.text.isNotEmpty && dueDate != null;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          TextField(
            controller: questionController,
            decoration: const InputDecoration(labelText: 'Question'),
          ),
          Text('Confidence: ${(confidence * 100).toStringAsFixed(0)}%'),
          Slider(
            value: confidence,
            min: 0.01,
            max: 0.99,
            divisions: 98,
            label: (confidence * 100).toStringAsFixed(0) + '%',
            onChanged: (value) {
              setState(() {
                confidence = value;
              });
            },
          ),
          Row(
            children: [
              Expanded(
                child: Text(dueDate == null
                    ? 'No date selected'
                    : 'Due: ${dueDate!.toLocal()}'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: dueDate ?? DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setState(() => dueDate = picked);
                  }
                },
                child: const Text('Select Date'),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: tagController,
                  decoration: const InputDecoration(labelText: 'Add a tag'),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () {
                  if (tagController.text.isNotEmpty) {
                    setState(() {
                      tags.add(tagController.text.trim());
                      tagController.clear();
                    });
                  }
                },
              ),
            ],
          ),

          // Display tags as chips
          Wrap(
            spacing: 6.0,
            children: tags
                .map((tag) => Chip(
                      label: Text(tag),
                      onDeleted: () {
                        setState(() {
                          tags.remove(tag);
                        });
                      },
                    ))
                .toList(),
          ),
          if (widget.withAnswer)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Answer:",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                DropdownButton<bool?>(
                  value: answer,
                  items: const [
                    DropdownMenuItem(
                      value: null,
                      child: Text("Not answered"),
                    ),
                    DropdownMenuItem(
                      value: true,
                      child: Text("Yes"),
                    ),
                    DropdownMenuItem(
                      value: false,
                      child: Text("No"),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      answer = value;
                    });
                  },
                ),
              ],
            ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: isEnabled ? _submit:null,
            child: Text(isEnabled?
                (
                  widget.initialPrediction == null
                  ? 'Add Prediction'
                  : 'Save Changes'
                )
                :'Fill question and date'),
          ),
        ],
      ),
    );
  }
}

Widget buildPredictionTable(String title, List<Prediction> predictions,BuildContext context) {
  final appState = context.watch<MyAppState>();
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      DataTable(
        columns: const [
          DataColumn(label: Text('Question')),
          DataColumn(label: Text('Confidence')),
          DataColumn(label: Text('Due Date')),
          DataColumn(label: Text('Action')),
          DataColumn(label: Text('Edit')),
        ],
        rows:predictions.map((p) => DataRow(cells: [
            DataCell(Text(p.question)),
            DataCell(Text('${(p.confidence * 100).toStringAsFixed(0)}%')),
            DataCell(Text(p.dueDate.toIso8601String().split('T').first)),
            DataCell(
              p.answer == null
                  ? ElevatedButton(
                      onPressed: () async {
                        final result = await showDialog<bool>(
                          context: context,
                          builder: (_) => _AnswerDialog(),
                        );
                        if (result != null) {
                          // Update the answer
                          appState.setAnswer(p, result);
                        }
                      },
                      child: const Text('Set Answer'),
                    )
                  : Text(p.answer! ? 'Yes' : 'No'),
            ),
            DataCell(
              IconButton(
                icon: const Icon(Icons.more_vert),
                onPressed: () {
                  showDialog(
                        context: context,
                        builder: (_) {
                          return AlertDialog(
                            title: const Text('Edit Prediction'),
                            content: PredictionForm(
                              initialPrediction: p, // pass the one to edit
                              onSubmit: (edited) {
                                appState.updatePrediction(p, edited);
                                Navigator.pop(context);
                              },
                              withAnswer : true,
                            ),
                          );
                        },
                      );
                },
              ),
            ),          
          ])).toList()
      ),
      const SizedBox(height: 24),
    ],
  );
}

class AnswerPanel extends StatelessWidget {
  const AnswerPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final appState = context.watch<MyAppState>();

    final unansweredPast = appState.listPredictions
        .where((p) => p.dueDate.isBefore(now) && p.answer == null)
        .toList();

    final answeredPast = appState.listPredictions
        .where((p) => p.dueDate.isBefore(now) && p.answer != null)
        .toList();

    final upcoming = appState.listPredictions
        .where((p) => p.dueDate.isAfter(now))
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primaryContainer, // Ensures consistent theme color
      body:SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            buildPredictionTable("🕓 Past due (Unanswered)", unansweredPast,context),
            buildPredictionTable("✅ Past due (Answered)", answeredPast,context),
            buildPredictionTable("📅 Upcoming", upcoming,context),
            ElevatedButton(
                onPressed: () {
                  context.read<MyAppState>().savePredictionsToFile();
                },
                child: const Text('Save Predictions'),
              ),   
          ],
        ),
    ));
  }

  // @override
  // Widget build(BuildContext context) {
  //   final appState = context.watch<MyAppState>();
  //   final predictions = appState.listPredictions;
  //   final dateFormat = DateFormat.yMd();

  //   return Column(
  //     children: [

  //       SingleChildScrollView(
  //         scrollDirection: Axis.horizontal,
  //         child: DataTable(
  //           columns: const [
  //             DataColumn(label: Text('Question')),
  //             DataColumn(label: Text('Prediction')),
  //             DataColumn(label: Text('Due Date')),
  //             DataColumn(label: Text('Answer')),
  //             DataColumn(label: Text('Action')),
  //           ],
  //           rows: predictions.map((prediction) {
  //             final confidencePercent = (prediction.confidence * 100).toStringAsFixed(1);
  //             final answerText = prediction.answer == null
  //                 ? 'Not answered'
  //                 : (prediction.answer! ? 'Yes' : 'No');
        
  //             return DataRow(cells: [
  //               DataCell(Text(prediction.question)),
  //               DataCell(Text('$confidencePercent %')),
  //               DataCell(Text(dateFormat.format(prediction.dueDate))),
  //               DataCell(Text(answerText)),
  //               DataCell(
  //                 ElevatedButton(
  //                   onPressed: () async {
  //                     final result = await showDialog<bool>(
  //                       context: context,
  //                       builder: (context) => _AnswerDialog(),
  //                     );
  //                     if (result != null) {
  //                       appState.setAnswer(prediction, result);
  //                     }
  //                   },
  //                   child: const Text('Set Answer'),
  //                 ),
  //               ),
  //             ]);
  //           }).toList(),
  //         ),
  //       ),
  //       ElevatedButton(
  //             onPressed: () {
  //               context.read<MyAppState>().savePredictionsToFile();
  //             },
  //             child: const Text('Save Predictions'),
  //           ),      
  //     ],
  //   );
  // }
}
class _AnswerDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Was your prediction correct?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('No'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Yes'),
        ),
      ],
    );
  }
}

