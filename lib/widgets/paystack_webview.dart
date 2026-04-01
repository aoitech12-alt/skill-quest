import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

// ── Build Paystack inline HTML ─────────────────────────────────────────────
String buildPaystackHtml({
  required String email,
  required String reference,
  required int amount,
  required String publicKey,
  required String callback,
}) {
  return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <script src="https://js.paystack.co/v1/inline.js"></script>
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body { background: #0F0F1A; display: flex; align-items: center;
           justify-content: center; height: 100vh; font-family: sans-serif; }
    .loading { color: white; font-size: 16px; text-align: center; }
    .spinner { width: 40px; height: 40px; border: 4px solid #333;
               border-top: 4px solid #FFD700; border-radius: 50%;
               animation: spin 1s linear infinite; margin: 0 auto 16px; }
    @keyframes spin { to { transform: rotate(360deg); } }
  </style>
</head>
<body>
  <div class="loading">
    <div class="spinner"></div>
    Opening payment...
  </div>
  <script>
    window.onload = function() {
      var handler = PaystackPop.setup({
        key: '$publicKey',
        email: '$email',
        amount: $amount,
        currency: 'NGN',
        ref: '$reference',
        callback: function(response) {
          window.PaystackFlutter.postMessage('success:' + response.reference);
        },
        onClose: function() {
          window.PaystackFlutter.postMessage('cancelled');
        }
      });
      handler.openIframe();
    };
  </script>
</body>
</html>
''';
}

// ─────────────────────────────────────────────────────────────────────────────
// PaystackWebView — shows Paystack inline inside the app
// ─────────────────────────────────────────────────────────────────────────────
class PaystackWebView extends StatefulWidget {
  final String html;
  final String reference;

  const PaystackWebView({super.key, required this.html, required this.reference});

  @override
  State<PaystackWebView> createState() => _PaystackWebViewState();
}

class _PaystackWebViewState extends State<PaystackWebView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'PaystackFlutter',
        onMessageReceived: (msg) {
          final message = msg.message;
          if (message.startsWith('success')) {
            Navigator.pop(context, 'success');
          } else if (message == 'cancelled') {
            Navigator.pop(context, 'cancelled');
          }
        },
      )
      ..loadHtmlString(widget.html);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        title: const Text('Secure Payment',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16)),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context, 'cancelled'),
        ),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
