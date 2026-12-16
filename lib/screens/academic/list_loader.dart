import 'package:flutter/material.dart';

import '../../services/exceptions.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_indicator.dart';

/// Akademisyen sekmelerinin ortak "veriyi yükle, listele" mantığı.
///
/// Sekme yalnızca [fetchItems] metodunu yazar; yükleniyor, hata, boş liste
/// ve aşağı çekip yenileme durumları burada ele alınır.
mixin ListLoader<W extends StatefulWidget, T> on State<W> {
  List<T> items = [];
  bool isLoading = true;
  String? loadError;

  /// En son başlatılan isteğin numarası; geç gelen eski cevaplar atılır.
  int _latestRequest = 0;

  Future<List<T>> fetchItems();

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final request = ++_latestRequest;
    var result = <T>[];
    String? error;
    try {
      result = await fetchItems();
    } on AppException catch (e) {
      error = e.message;
    } catch (e) {
      debugPrint('Liste yüklenemedi: $e');
      error = 'Veriler yüklenemedi.';
    }
    if (!mounted || request != _latestRequest) return;
    setState(() {
      items = result;
      loadError = error;
      isLoading = false;
    });
  }

  /// Listeyi boşaltıp yükleniyor göstergesiyle baştan yükler.
  Future<void> restart() {
    setState(() {
      items = [];
      loadError = null;
      isLoading = true;
    });
    return reload();
  }

  Widget buildList({
    required String emptyMessage,
    required IconData emptyIcon,
    required Widget Function(T item) itemBuilder,
    EdgeInsets padding = const EdgeInsets.all(16),
  }) {
    if (isLoading) return const LoadingIndicator();

    if (loadError != null) {
      return _refreshable(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmptyState(message: loadError!, icon: Icons.error_outline),
            TextButton(onPressed: restart, child: const Text('Tekrar dene')),
          ],
        ),
      );
    }

    if (items.isEmpty) {
      return _refreshable(EmptyState(message: emptyMessage, icon: emptyIcon));
    }

    return RefreshIndicator(
      onRefresh: reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        itemCount: items.length,
        itemBuilder: (_, i) => itemBuilder(items[i]),
      ),
    );
  }

  /// Boş liste ve hata durumunda da aşağı çekip yenilemeyi mümkün kılar:
  /// içerik ekran yüksekliğinde, kaydırılabilir bir alana yerleştirilir.
  Widget _refreshable(Widget child) {
    return RefreshIndicator(
      onRefresh: reload,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
