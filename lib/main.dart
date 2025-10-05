import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Face Detection',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ImagePickerPage(),
    );
  }
}

class ImagePickerPage extends StatefulWidget {
  const ImagePickerPage({super.key});

  @override
  State<ImagePickerPage> createState() => _ImagePickerPageState();
}

class _ImagePickerPageState extends State<ImagePickerPage> {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  String result = '';
  List<Face> detectedFaces = [];
  Size imageSize = Size.zero;

  late FaceDetector faceDetector;

  @override
  void initState() {
    super.initState();
    final options = FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: true,
      enableContours: true,
      enableTracking: true,
      performanceMode: FaceDetectorMode.fast,
    );
    faceDetector = FaceDetector(options: options);
  }

  @override
  void dispose() {
    faceDetector.close();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
      _faceDetection();
    } catch (e) {
      _showErrorDialog('Erro ao selecionar imagem da galeria: $e');
    }
  }

  Future<void> _takePicture() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
      _faceDetection();
    } catch (e) {
      _showErrorDialog('Erro ao tirar foto: $e');
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Erro'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  _faceDetection() async {
    if (_selectedImage == null) return;

    try {
      // Obter dimensões da imagem
      final image = await decodeImageFromList(
        _selectedImage!.readAsBytesSync(),
      );

      InputImage inputImage = InputImage.fromFile(_selectedImage!);
      final List<Face> faces = await faceDetector.processImage(inputImage);

      print('Faces detectadas: ${faces.length}');
      print('Tamanho da imagem: ${image.width}x${image.height}');

      setState(() {
        detectedFaces = faces;
        imageSize = Size(image.width.toDouble(), image.height.toDouble());
        result = 'Faces detectadas: ${faces.length}';
      });

      // Debug das coordenadas das faces
      for (int i = 0; i < faces.length; i++) {
        final face = faces[i];
        print('Face $i: ${face.boundingBox}');
      }
    } catch (e) {
      print('Erro na detecção de faces: $e');
      _showErrorDialog('Erro na detecção de faces: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Detection'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _selectedImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        children: [
                          Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                          if (detectedFaces.isNotEmpty)
                            CustomPaint(
                              painter: FaceDetectorPainter(
                                detectedFaces,
                                imageSize,
                              ),
                              size: const Size(
                                double.infinity,
                                double.infinity,
                              ),
                            ),
                        ],
                      ),
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.image, size: 80, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'Nenhuma imagem selecionada',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _pickImageFromGallery,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galeria'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _takePicture,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Câmera'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (_selectedImage != null) ...[
              const SizedBox(height: 20),
              if (result.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Text(
                    result,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedImage = null;
                    result = '';
                    detectedFaces = [];
                    imageSize = Size.zero;
                  });
                },
                icon: const Icon(Icons.clear),
                label: const Text('Limpar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FaceDetectorPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;

  FaceDetectorPainter(this.faces, this.imageSize);

  @override
  void paint(Canvas canvas, Size size) {
    if (faces.isEmpty) return;

    print('CustomPainter - Canvas size: ${size.width}x${size.height}');
    print('CustomPainter - Image size: ${imageSize.width}x${imageSize.height}');

    final Paint paint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    final Paint fillPaint = Paint()
      ..color = Colors.red.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    // Calcular fatores de escala
    final double scaleX = size.width / imageSize.width;
    final double scaleY = size.height / imageSize.height;

    print('Fatores de escala: scaleX=$scaleX, scaleY=$scaleY');

    for (int i = 0; i < faces.length; i++) {
      final Face face = faces[i];
      final Rect boundingBox = face.boundingBox;

      // Aplicar escala às coordenadas
      final scaledRect = Rect.fromLTRB(
        boundingBox.left * scaleX,
        boundingBox.top * scaleY,
        boundingBox.right * scaleX,
        boundingBox.bottom * scaleY,
      );

      print('Face $i - Original: $boundingBox');
      print('Face $i - Scaled: $scaledRect');

      // Desenha fundo semi-transparente
      canvas.drawRect(scaledRect, fillPaint);

      // Desenha retângulo ao redor da face
      canvas.drawRect(scaledRect, paint);

      // Adiciona texto com número da face
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'Face ${i + 1}',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(scaledRect.left, scaledRect.top - 25));

      // Desenha pontos dos landmarks se disponíveis
      final landmarks = face.landmarks;
      final Paint landmarkPaint = Paint()
        ..color = Colors.blue
        ..style = PaintingStyle.fill;

      landmarks.forEach((landmarkType, landmark) {
        if (landmark != null) {
          canvas.drawCircle(
            Offset(
              landmark.position.x.toDouble() * scaleX,
              landmark.position.y.toDouble() * scaleY,
            ),
            6.0,
            landmarkPaint,
          );
        }
      });
    }
  }

  @override
  bool shouldRepaint(FaceDetectorPainter oldDelegate) {
    return oldDelegate.faces != faces || oldDelegate.imageSize != imageSize;
  }
}
