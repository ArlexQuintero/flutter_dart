import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/gemini_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();

  final List<Map<String, String>> _messages = [];

  late final GeminiService _gemini;
  final SpeechToText _speech = SpeechToText();

  bool _loading = false;
  bool _speechInitialized = false;
  bool _isListening = false;
  String? _speechLocaleId;

  static const String _envApiKey = String.fromEnvironment('GEMINI_API_KEY');


  @override
  void initState() {
    super.initState();

    _gemini = GeminiService(apiKey: _envApiKey);
  }

  Future<bool> _showApiKeyDialog() async {
    String apiKeyInput = '';
    bool obscure = true;

    final savedKey = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void submit() {
              final value = apiKeyInput.trim();
              if (value.isNotEmpty) {
                Navigator.of(dialogContext).pop(value);
              }
            }

            return AlertDialog(
              title: const Text('Configurar API Key de Gemini'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ingresa tu clave de Google AI Studio (aistudio.google.com) '
                    'o ejecuta la app con --dart-define=GEMINI_API_KEY=TU_CLAVE.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    autofocus: true,
                    obscureText: obscure,
                    onChanged: (value) => apiKeyInput = value,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      hintText: 'AIza...',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setDialogState(() {
                            obscure = !obscure;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: submit,
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (savedKey != null && savedKey.isNotEmpty) {
      setState(() {
        _gemini.setApiKey(savedKey);
      });
      return true;
    }

    return false;
  }

  Future<void> _sendMessage() async {
    final question = _controller.text.trim();

    if (question.isEmpty || _loading) {
      return;
    }

    if (!_gemini.hasApiKey) {
      final configured = await _showApiKeyDialog();
      if (!mounted || !configured) {
        return;
      }
    }

    setState(() {
      _messages.add({
        'role': 'user',
        'text': question,
      });

      _loading = true;
      _controller.clear();
    });

    try {
      final answer = await _gemini.sendMessage(question);

      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'model',
          'text': answer,
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'model',
          'text': 'No fue posible obtener una respuesta: $e',
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _toggleListening() async {
    if (_loading) return;

    if (_isListening) {
      await _stopListening();
      return;
    }

    if (!_speechInitialized) {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() {
              _isListening = false;
            });
          }
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error de voz: ${error.errorMsg}'),
            ),
          );
        },
      );

      if (!mounted) return;

      if (!available) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'El reconocimiento de voz no está disponible o fue denegado.',
            ),
          ),
        );
        return;
      }

      final locales = await _speech.locales();
      final spanishLocale = locales.where(
        (locale) => locale.localeId.toLowerCase().startsWith('es'),
      );
      if (spanishLocale.isNotEmpty) {
        _speechLocaleId = spanishLocale.first.localeId;
      }

      _speechInitialized = true;
    }

    setState(() {
      _isListening = true;
    });

    await _speech.listen(
      onResult: _onSpeechResult,
      listenOptions: SpeechListenOptions(
        localeId: _speechLocaleId,
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (!mounted) return;

    setState(() {
      _isListening = false;
    });

    if (_controller.text.trim().isNotEmpty && !_loading) {
      await _sendMessage();
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;

    setState(() {
      _controller.text = result.recognizedWords;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    });

    if (result.finalResult) {
      setState(() {
        _isListening = false;
      });
      if (_controller.text.trim().isNotEmpty && !_loading) {
        _sendMessage();
      }
    }
  }

  @override
  void dispose() {
    _speech.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nexia AI'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'Configurar API Key',
            onPressed: _loading ? null : _showApiKeyDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Nueva conversación',
            onPressed: _loading
                ? null
                : () {
                    setState(() {
                      _messages.clear();
                      _gemini.clearHistory();
                    });
                  },
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_gemini.hasApiKey)
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Falta configurar la API Key de Gemini.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: _showApiKeyDialog,
                    child: const Text('Configurar'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];

                final isUser = message['role'] == 'user';

                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.80,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.deepPurple : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      message['text'] ?? '',
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(10),
              child: CircularProgressIndicator(),
            ),
          if (_isListening)
            Container(
              width: double.infinity,
              color: Colors.deepPurple.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: const Row(
                children: [
                  Icon(Icons.graphic_eq, color: Colors.deepPurple),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Escuchando... habla ahora y se enviará automáticamente.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.deepPurple,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                IconButton(
                  onPressed: _loading ? null : _toggleListening,
                  tooltip: _isListening ? 'Detener voz' : 'Hablar por voz',
                  icon: Icon(
                    _isListening ? Icons.stop_circle : Icons.mic,
                    color: _isListening ? Colors.red : Colors.deepPurple,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !_loading,
                    decoration: InputDecoration(
                      hintText: _isListening
                          ? 'Escuchando...'
                          : 'Escribe tu pregunta...',
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _loading ? null : _sendMessage,
                  icon: const Icon(
                    Icons.send,
                    color: Colors.deepPurple,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
