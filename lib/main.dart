import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

// Quote model
class Quote {
  final String author;
  final String quote;

  Quote({
    required this.author,
    required this.quote,
  });

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      author: json['author'] ?? '',
      quote: json['quote'] ?? '',
    );
  }
}

// Parsing function runs on a separate isolate
List<Quote> parseQuotes(dynamic responseData, int limit) {
  final List<dynamic> quotesJson = responseData['quotes'];
  final allQuotes = quotesJson.map((json) => Quote.fromJson(json)).toList();
  // Return only up to limit
  return allQuotes.length > limit ? allQuotes.sublist(0, limit) : allQuotes;
}

// Helper for compute that takes one argument, wraps parseQuotes with limit
class ParseQuotesArgs {
  final dynamic responseData;
  final int limit;
  ParseQuotesArgs(this.responseData, this.limit);
}

List<Quote> parseQuotesWrapper(ParseQuotesArgs args) {
  return parseQuotes(args.responseData, args.limit);
}

// API service
class ApiService {
  final Dio _dio;

  ApiService()
      : _dio = Dio(
    BaseOptions(
      baseUrl: "https://dummyjson.com",
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  Future<List<Quote>> getQuotes({int limit = 10}) async {
    try {
      final response = await _dio.get("/quotes");
      // Use compute to parse JSON on a background thread with limit
      return compute(parseQuotesWrapper, ParseQuotesArgs(response.data, limit));
    } catch (e) {
      print("Error fetching quotes: $e");
      return [];
    }
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quotes API Demo',
      theme: ThemeData.dark(),
      home: const QuotesScreen(),
    );
  }
}

class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key});

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  late Future<List<Quote>> _futureQuotes;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    // Fetch only 10 quotes
    _futureQuotes = _apiService.getQuotes(limit: 10);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Quotes")),
      body: FutureBuilder<List<Quote>>(
        future: _futureQuotes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No quotes found"));
          } else {
            final quotes = snapshot.data!;
            return ListView.separated(
              padding: const EdgeInsets.all(8),
              separatorBuilder: (_, __) => const SizedBox(height: 5),
              itemCount: quotes.length,
              itemBuilder: (context, index) {
                return QuoteCard(quote: quotes[index]);
              },
            );
          }
        },
      ),
    );
  }
}

class QuoteCard extends StatelessWidget {
  final Quote quote;

  const QuoteCard({super.key, required this.quote});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStyledText("Author: ", quote.author),
            const SizedBox(height: 6),
            _buildStyledText("Quote: ", quote.quote),
          ],
        ),
      ),
    );
  }

  Widget _buildStyledText(String label, String value) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
