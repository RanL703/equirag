import 'package:flutter/material.dart';

/// Screen for uploading datasets
class UploadScreen extends StatefulWidget {
  const UploadScreen({Key? key}) : super(key: key);

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Dataset'),
      ),
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // TODO: Add file picker widget
                  // TODO: Add upload progress indicator
                  // TODO: Add dataset preview
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      // TODO: Handle upload
                    },
                    child: const Text('Upload Dataset'),
                  ),
                ],
              ),
      ),
    );
  }
}
