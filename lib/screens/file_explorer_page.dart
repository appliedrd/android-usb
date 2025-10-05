import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/usb_storage_service.dart';
import '../services/sandbox_service.dart';
import '../services/file_storage_service.dart';
import '../widgets/file_list_item.dart';

class FileExplorerPage extends StatefulWidget {
  const FileExplorerPage({super.key});

  @override
  State<FileExplorerPage> createState() => _FileExplorerPageState();
}

class _FileExplorerPageState extends State<FileExplorerPage> {
  final UsbStorageService _usbService = UsbStorageService();
  final SandboxService _sandboxService = SandboxService();
  final FileStorageService _fileStorage = FileStorageService();

  List<String> _sourceFiles = [];
  String? _sourceTree;
  String? _destTree;
  final Set<String> _selected = {};

  bool _isLoading = false;
  String? _errorMessage;
  bool _isUsbStorage = false;
  List<String> _sandboxFiles = [];

  // --- SOURCE: Use custom native method to pick USB folder and list files
  Future<void> _selectSourceAndList() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _sourceFiles = [];
      _selected.clear();
      _sourceTree = null;
      _isUsbStorage = false;
    });

    try {
      final String treeUriString = await _usbService.pickDirectory();
      debugPrint('Tree URI received: $treeUriString');

      _isUsbStorage = _usbService.isUsbStorage(treeUriString);

      setState(() {
        _sourceTree = treeUriString;
      });

      final List<String> files = await _usbService.listFiles();
      debugPrint('Total files found: ${files.length}');
      if (files.isNotEmpty) {
        debugPrint('First file: ${files.first}');
      }

      setState(() {
        _sourceFiles = files;
        _isLoading = false;
        if (_sourceFiles.isEmpty) {
          _errorMessage = "No files found in the selected directory.";
        }
      });
    } on PlatformException catch (e) {
      debugPrint('Platform exception: ${e.code} - ${e.message}');
      setState(() {
        _errorMessage = e.code == "CANCELLED"
            ? "Folder selection was cancelled."
            : "Error: ${e.message}";
        _isLoading = false;
      });
    } catch (e, st) {
      debugPrint('Exception in _selectSourceAndList: $e\n$st');
      setState(() {
        _errorMessage = "Error: $e";
        _isLoading = false;
      });
    }
  }

  // --- DEST: pick destination folder
  Future<void> _selectDestination() async {
    try {
      final String treeUriString = await _usbService.pickDirectory();
      debugPrint('Destination URI received: $treeUriString');
      setState(() {
        _destTree = treeUriString;
      });
    } on PlatformException catch (e) {
      debugPrint('Destination selection cancelled or error: ${e.code}');
      if (e.code != "CANCELLED") {
        setState(() {
          _errorMessage = "Error selecting destination: ${e.message}";
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Error selecting destination: $e";
      });
    }
  }

  // --- COPY TO DESTINATION
  Future<void> _copySelected({bool copyAll = false}) async {
    if (_sourceTree == null) {
      setState(() => _errorMessage = "Pick a source folder first.");
      return;
    }
    if (_destTree == null) {
      setState(() => _errorMessage = "Pick a destination folder first.");
      return;
    }

    final items = copyAll ? _sourceFiles : _selected.toList();
    if (items.isEmpty) {
      setState(() => _errorMessage = "No files selected to copy.");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _sandboxService.copyFiles(items, _destTree!);
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                "Copied: ${result['success']}, Failed: ${result['failed']}"),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Error copying files: $e";
        _isLoading = false;
      });
    }
  }

  // --- COPY TO SANDBOX
  Future<void> _copyToSandbox({bool copyAll = false}) async {
    if (_sourceTree == null) {
      setState(() => _errorMessage = "Pick a source folder first.");
      return;
    }

    final items = copyAll ? _sourceFiles : _selected.toList();
    if (items.isEmpty) {
      setState(() => _errorMessage = "No files selected to copy.");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final String sandboxPath = await _sandboxService.getSandboxPath();
      debugPrint('Copying files to sandbox: $sandboxPath');

      final result = await _sandboxService.copyFilesToSandbox(items);

      setState(() {
        _sandboxFiles = result['copiedFiles'] as List<String>;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                "Copied to sandbox: ${result['success']} file(s) ✓, ${result['failed']} failed"),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e, st) {
      debugPrint('Exception in _copyToSandbox: $e\n$st');
      setState(() {
        _errorMessage = "Error copying to sandbox: $e";
        _isLoading = false;
      });
    }
  }

  // --- VIEW SANDBOX FILES
  Future<void> _viewSandboxFiles() async {
    try {
      final files = await _sandboxService.listSandboxFiles();

      setState(() {
        _sandboxFiles = files;
      });

      if (mounted) {
        if (files.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("No files in sandbox")),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Found ${files.length} file(s) in sandbox")),
          );
        }
      }
    } catch (e) {
      debugPrint('Error viewing sandbox: $e');
      setState(() => _errorMessage = "Error viewing sandbox: $e");
    }
  }

  // --- CLEAR SANDBOX
  Future<void> _clearSandbox() async {
    try {
      final deleted = await _sandboxService.clearSandbox();

      setState(() {
        _sandboxFiles.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Cleared sandbox: $deleted file(s) deleted"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error clearing sandbox: $e');
      setState(() => _errorMessage = "Error clearing sandbox: $e");
    }
  }

  Future<void> _clearPermissions() async {
    setState(() {
      _sourceFiles.clear();
      _selected.clear();
      _sourceTree = null;
      _destTree = null;
      _errorMessage = null;
      _isUsbStorage = false;
    });
  }

  // --- TEST PROFILE WRITE
  Future<void> _testWriteProfile() async {
    final success = await _fileStorage.writeProfileExample();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? "✓ Profile written to profile/profile.txt"
              : "✗ Failed to write profile"),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  // --- TEST PROFILE READ
  Future<void> _testReadProfile() async {
    final data = await _fileStorage.readProfileExample();
    if (mounted) {
      if (data != null) {
        // Show dialog with profile data
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Profile Data'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: data.entries
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text('${e.key}: ${e.value}'),
                      ),
                    )
                    .toList(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✗ No profile file found. Write one first!"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sourceInfo = _sourceTree == null
        ? 'No source selected'
        : 'Source: $_sourceTree${_isUsbStorage ? ' (USB Storage)' : ''}\nFiles: ${_sourceFiles.length}';
    final destInfo =
        _destTree == null ? 'No destination selected' : 'Destination: $_destTree';
    final sandboxInfo = _sandboxFiles.isEmpty
        ? 'Sandbox: empty'
        : 'Sandbox: ${_sandboxFiles.length} file(s)';

    return Scaffold(
      appBar: AppBar(
        title: const Text('SAF File Explorer'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        elevation: 2,
        actions: [
          IconButton(
            tooltip: 'View sandbox files',
            onPressed: _viewSandboxFiles,
            icon: const Icon(Icons.folder_copy),
          ),
          IconButton(
            tooltip: 'Clear sandbox',
            onPressed: _clearSandbox,
            icon: const Icon(Icons.delete_sweep),
          ),
          IconButton(
            tooltip: 'Clear permissions',
            onPressed: _clearPermissions,
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: Column(
        children: [
          // Controls
          SingleChildScrollView(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sourceInfo, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(destInfo, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(sandboxInfo,
                      style:
                          const TextStyle(fontSize: 13, color: Colors.deepPurple)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _isLoading ? null : _selectSourceAndList,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.folder_open),
                        label: Text(_isLoading ? 'Loading…' : 'Choose Source'),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isLoading ? null : _selectDestination,
                        icon: const Icon(Icons.drive_folder_upload),
                        label: const Text('Choose Destination'),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isLoading || _sourceFiles.isEmpty
                            ? null
                            : () => _copyToSandbox(copyAll: true),
                        icon: const Icon(Icons.download),
                        label: const Text('Copy All to Sandbox'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isLoading || _selected.isEmpty
                            ? null
                            : () => _copyToSandbox(copyAll: false),
                        icon: const Icon(Icons.download),
                        label: Text(
                            'Copy Selected to Sandbox (${_selected.length})'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isLoading ||
                                _sourceFiles.isEmpty ||
                                _destTree == null
                            ? null
                            : () => _copySelected(copyAll: true),
                        icon: const Icon(Icons.copy_all),
                        label: const Text('Copy All to Dest'),
                      ),
                      ElevatedButton.icon(
                        onPressed:
                            _isLoading || _selected.isEmpty || _destTree == null
                                ? null
                                : () => _copySelected(copyAll: false),
                        icon: const Icon(Icons.content_copy),
                        label: Text('Copy Selected to Dest (${_selected.length})'),
                      ),
                      // Test Profile Buttons - Always visible
                      ElevatedButton.icon(
                        onPressed: _testWriteProfile,
                        icon: const Icon(Icons.save),
                        label: const Text('Write Profile'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _testReadProfile,
                        icon: const Icon(Icons.visibility),
                        label: const Text('Read Profile'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    )
                  ],
                ],
              ),
            ),
          ),

          // File list
          Expanded(
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Scanning folder recursively…'),
                      ],
                    ),
                  )
                : _sourceFiles.isEmpty
                    ? SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 40),
                              const Icon(Icons.folder_outlined,
                                  size: 64, color: Colors.grey),
                              const SizedBox(height: 12),
                              const Text('Choose a source folder to list files'),
                              const SizedBox(height: 32),
                              const Divider(),
                              const SizedBox(height: 16),
                              const Text('Test Profile File Operations:',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: _testWriteProfile,
                                    icon: const Icon(Icons.save),
                                    label: const Text('Write Profile'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: _testReadProfile,
                                    icon: const Icon(Icons.visibility),
                                    label: const Text('Read Profile'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _sourceFiles.length,
                        itemBuilder: (_, i) => FileListItem(
                          uri: _sourceFiles[i],
                          isSelected: _selected.contains(_sourceFiles[i]),
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                _selected.add(_sourceFiles[i]);
                              } else {
                                _selected.remove(_sourceFiles[i]);
                              }
                            });
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

