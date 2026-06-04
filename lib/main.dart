gitimport 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

const String apiKey = "51ad92fb0027699074e48ce8ef482e73";

/// ================= MODEL =================
class NewsArticle {
  final String title;
  final String description;
  final String image;
  final String content;
  final String url;

  NewsArticle({
    required this.title,
    required this.description,
    required this.image,
    required this.content,
    required this.url,
  });
}

/// ================= APP =================
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool darkMode = false;
  bool loggedIn = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(useMaterial3: true),
      darkTheme: ThemeData.dark(),
      home: loggedIn
          ? HomeScreen(
              toggleTheme: () {
                setState(() => darkMode = !darkMode);
              },
            )
          : LoginScreen(
              onLogin: () {
                setState(() => loggedIn = true);
              },
            ),
    );
  }
}

/// ================= LOGIN =================
class LoginScreen extends StatelessWidget {
  final VoidCallback onLogin;

  const LoginScreen({super.key, required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(onPressed: onLogin, child: const Text("Login")),
      ),
    );
  }
}

/// ================= HOME =================
class HomeScreen extends StatefulWidget {
  final VoidCallback toggleTheme;

  const HomeScreen({super.key, required this.toggleTheme});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<NewsArticle> news = [];
  List<NewsArticle> bookmarks = [];
  bool loading = true;

  String country = "in";
  String query = "";

  Timer? timer;

  @override
  void initState() {
    super.initState();
    fetchNews();

    timer = Timer.periodic(const Duration(seconds: 60), (t) {
      fetchNews();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  /// ================= FETCH NEWS =================
  Future<void> fetchNews() async {
    setState(() => loading = true);

    try {
      final url = query.isEmpty
          ? "https://gnews.io/api/v4/top-headlines?country=$country&lang=en&max=10&apikey=$apiKey"
          : "https://gnews.io/api/v4/search?q=$query&lang=en&apikey=$apiKey";

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          news = (data['articles'] as List).map((e) {
            return NewsArticle(
              title: e['title'] ?? "No title",
              description: e['description'] ?? "",
              image:
                  (e['image'] != null &&
                      e['image'].toString().startsWith("http"))
                  ? e['image']
                  : "https://images.unsplash.com/photo-1504711434969-e33886168f5c",
              content: e['content'] ?? "",
              url: e['url'] ?? "",
            );
          }).toList();

          loading = false;
        });
      } else {
        throw Exception("API failed");
      }
    } catch (e) {
      setState(() {
        loading = false;
      });
    }
  }

  /// ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("📰 Smart News"),
        actions: [
          IconButton(
            icon: const Icon(Icons.dark_mode),
            onPressed: widget.toggleTheme,
          ),
        ],
      ),
      body: Column(
        children: [
          /// SEARCH
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              decoration: const InputDecoration(
                hintText: "Search...",
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: (v) {
                query = v;
                fetchNews();
              },
            ),
          ),

          /// COUNTRY
          DropdownButton(
            value: country,
            items: ["in", "us", "gb"]
                .map(
                  (c) =>
                      DropdownMenuItem(value: c, child: Text(c.toUpperCase())),
                )
                .toList(),
            onChanged: (v) {
              setState(() {
                country = v!;
                query = "";
              });
              fetchNews();
            },
          ),

          /// NEWS LIST
          Expanded(
            child: loading
                ? const SkeletonLoader()
                : RefreshIndicator(
                    onRefresh: fetchNews,
                    child: ListView.builder(
                      itemCount: news.length,
                      itemBuilder: (context, index) {
                        final article = news[index];
                        final isBookmarked = bookmarks.contains(article);

                        return buildNewsCard(article, isBookmarked, index);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// ================= CARD =================
  Widget buildNewsCard(NewsArticle article, bool isBookmarked, int index) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + index * 50),
      margin: const EdgeInsets.all(12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              children: [
                /// IMAGE
                Stack(
                  children: [
                    Image.network(
                      article.image,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 200,
                        color: Colors.grey,
                        child: const Icon(Icons.image),
                      ),
                    ),

                    /// BOOKMARK
                    Positioned(
                      top: 10,
                      right: 10,
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              isBookmarked
                                  ? bookmarks.remove(article)
                                  : bookmarks.add(article);
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                /// TEXT
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        article.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(article.description),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            child: const Text("Read Full"),
                            onPressed: () async {
                              final uri = Uri.parse(article.url);
                              await launchUrl(uri);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ================= SKELETON =================
class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 6,
      itemBuilder: (_, _) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// ================= DETAIL =================
class DetailScreen extends StatelessWidget {
  final NewsArticle article;

  const DetailScreen(this.article, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Detail")),
      body: Column(
        children: [
          Image.network(article.image),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(article.title),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(article.content),
          ),
        ],
      ),
    );
  }
}
