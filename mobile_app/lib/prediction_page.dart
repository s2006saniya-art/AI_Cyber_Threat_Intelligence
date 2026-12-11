
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

const String predictionApiUrl = 'http://127.0.0.1:8000/api/predict';

const Color pageBackground = Color(0xFFF4F7FB);
const Color pageCard = Color(0xFFFFFFFF);
const Color pagePurple = Color(0xFF1E3A5F);
const Color pageMuted = Color(0xFF64748B);

class PredictionPage extends StatefulWidget {
  const PredictionPage({super.key});

  @override
  State<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends State<PredictionPage> {
  PlatformFile? selectedFile;
  Uint8List? selectedFileBytes;

  bool isLoading = false;
  String? errorMessage;
  Map<String, dynamic>? predictionResult;

  // Select CSV file
  Future<void> selectCsv() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedFile = file;
        selectedFileBytes = bytes;
        predictionResult = null;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'File selection failed: $e';
      });
    }
  }

  // Upload CSV and get predictions from FastAPI
  Future<void> uploadAndPredict() async {
    if (selectedFile == null || selectedFileBytes == null) {
      setState(() {
        errorMessage = 'Please select a CSV file first.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      predictionResult = null;
    });

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(predictionApiUrl),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          selectedFileBytes!,
          filename: selectedFile!.name,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 120),
      );

      final response = await http.Response.fromStream(streamedResponse);

      dynamic data;

      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = {'detail': response.body};
      }

      if (!mounted) return;

      if (response.statusCode == 200) {
        if (data is Map<String, dynamic>) {
          setState(() {
            predictionResult = data;
          });
        } else {
          setState(() {
            errorMessage = 'Unexpected response received from prediction API.';
          });
        }
      } else {
        final detail = data is Map ? data['detail'] : null;

        setState(() {
          errorMessage = detail?.toString() ??
              'Prediction failed. HTTP ${response.statusCode}';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage =
            'Unable to connect to prediction API. Check FastAPI and try again. ($e)';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: DefaultTextStyle(
        style: const TextStyle(color: Color(0xFF172033)),
        child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Row(
              children: [
                Icon(
                  Icons.psychology,
                  color: pagePurple,
                  size: 30,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Threat Prediction',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Upload network traffic CSV for analysis',
                        style: TextStyle(
                          color: pageMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // CSV upload card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: pageCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: pagePurple.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_upload_outlined,
                    size: 55,
                    color: pagePurple,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Upload Network Traffic CSV',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select a CSV containing the 71 required network traffic features.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: pageMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 20),

                  OutlinedButton.icon(
                    onPressed: isLoading ? null : selectCsv,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Choose CSV File'),
                  ),

                  if (selectedFile != null) ...[
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.description,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              selectedFile!.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isLoading ? null : uploadAndPredict,
                        icon: const Icon(Icons.security),
                        label: const Text('Analyze with AI'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: pagePurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            vertical: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (isLoading) ...[
              const SizedBox(height: 25),
              const Center(
                child: CircularProgressIndicator(),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'Analyzing network traffic...',
                  style: TextStyle(color: pageMuted),
                ),
              ),
            ],

            if (errorMessage != null) ...[
              const SizedBox(height: 20),
              _messageCard(errorMessage!, Colors.redAccent),
            ],

            if (predictionResult != null) ...[
              const SizedBox(height: 25),
              _buildResults(),
            ],
          ],
        ),
      ),
      ),
    );
  }

  // Error message card
  Widget _messageCard(String message, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pageCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        message,
        style: TextStyle(color: color),
      ),
    );
  }

  // Prediction results
  Widget _buildResults() {
    final data = predictionResult!;

    final rawDistribution = data['attack_distribution'];
    final distribution = rawDistribution is Map
        ? Map<String, dynamic>.from(rawDistribution)
        : <String, dynamic>{};

    final total = (data['total_records'] as num?)?.toInt() ?? 0;
    final benign = (data['benign_records'] as num?)?.toInt() ?? 0;
    final malicious = (data['malicious_records'] as num?)?.toInt() ?? 0;

    final rawPredictions = data['predictions'];
    final predictions = rawPredictions is List
        ? rawPredictions
        : <dynamic>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Prediction Results',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        Row(
          children: [
            Expanded(
              child: _resultStat(
                'Total Records',
                total,
                pagePurple,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _resultStat(
                'Benign',
                benign,
                Colors.green,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        _resultStat(
          'Malicious Predictions',
          malicious,
          Colors.redAccent,
        ),

        const SizedBox(height: 22),

        const Text(
          'Attack Distribution',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 12),

        if (distribution.isEmpty)
          const Text(
            'No attack distribution data received.',
            style: TextStyle(color: pageMuted),
          )
        else
          ...distribution.entries.map((entry) {
            final count = (entry.value as num).toInt();

            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: pageCard,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(entry.key)),
                  Text(
                    count.toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: pagePurple,
                    ),
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: 20),

        const Text(
          'Individual Predictions',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        if (predictions.isEmpty)
          const Text(
            'No individual predictions received.',
            style: TextStyle(color: pageMuted),
          )
        else
          ...predictions.take(20).map((item) {
            final prediction = Map<String, dynamic>.from(item);

            final attack =
                prediction['attack_type']?.toString() ?? 'Unknown';

            final confidence =
                prediction['confidence_percent'] ?? 0;

            final isBenign = attack.toUpperCase() == 'BENIGN';

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pageCard,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    isBenign
                        ? Icons.check_circle
                        : Icons.warning_amber,
                    color: isBenign
                        ? Colors.green
                        : Colors.redAccent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Row ${prediction['row'] ?? '-'}'),
                        Text(
                          attack,
                          style: const TextStyle(
                            color: pageMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$confidence%',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),

        if (predictions.length > 20)
          Text(
            'Showing first 20 of ${predictions.length} predictions.',
            style: const TextStyle(
              color: pageMuted,
              fontSize: 11,
            ),
          ),

        const SizedBox(height: 10),

        const Text(
          'Predictions generated by the project XGBoost model.',
          style: TextStyle(
            color: pageMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  // Result statistic card
  Widget _resultStat(String title, int value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pageCard,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: pageMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
