import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/models/inventory_item.dart';
import 'package:repair_pro/services/app_state.dart';
import 'package:repair_pro/widgets/empty_state.dart';
import 'package:repair_pro/widgets/item_card.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Inventory', style: theme.textTheme.titleLarge),
        actions: [
          if (appState.lowStockCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Tooltip(
                message: '${appState.lowStockCount} items low in stock',
                child: Chip(
                  side: BorderSide.none,
                  backgroundColor: const Color(0xFFFEF2F2), // Light red
                  labelStyle: const TextStyle(
                    color: Color(0xFFEF4444),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  avatar: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFEF4444),
                    size: 16,
                  ),
                  label: Text('${appState.lowStockCount} Low'),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search and filters
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (val) => appState.updateSearchQuery(val),
                    decoration: InputDecoration(
                      hintText: 'Search items...',
                      prefixIcon: const Icon(Icons.search),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outline.withOpacity(0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outline.withOpacity(0.2),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Categories horizontal list
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: appState.categories.length,
              itemBuilder: (context, index) {
                final cat = appState.categories[index];
                final isSelected = appState.selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) => appState.updateSelectedCategory(cat),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // Inventory Grid / List
          Expanded(
            child: appState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : appState.filteredItems.isEmpty
                    ? const EmptyState(
                        icon: Icons.inventory_2_outlined,
                        message: 'No items in inventory matching filters.',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          childAspectRatio: 0.65,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: appState.filteredItems.length,
                        itemBuilder: (context, index) {
                          final item = appState.filteredItems[index];
                          return ItemCard(
                            item: item,
                            onEdit: () => _showAddEditItemDialog(context, item),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditItemDialog(context, null),
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
    );
  }

  // Add or Edit Item Dialog
  void _showAddEditItemDialog(BuildContext context, InventoryItem? item) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Item Form',
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) {
        return _ItemFormDialog(item: item);
      },
    );
  }
}

class _ItemFormDialog extends StatefulWidget {
  final InventoryItem? item;

  const _ItemFormDialog({this.item});

  @override
  State<_ItemFormDialog> createState() => _ItemFormDialogState();
}

class _ItemFormDialogState extends State<_ItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _buyingController;
  late TextEditingController _sellingController;
  late TextEditingController _quantityController;
  late TextEditingController _categoryController;
  late TextEditingController _notesController;

  File? _selectedImage;
  String _currentImageUrl = '';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _buyingController = TextEditingController(text: item != null ? item.buyingPrice.toStringAsFixed(2) : '');
    _sellingController = TextEditingController(text: item != null ? item.sellingPrice.toStringAsFixed(2) : '');
    _quantityController = TextEditingController(text: item != null ? item.quantity.toString() : '');
    _categoryController = TextEditingController(text: item?.category ?? '');
    _notesController = TextEditingController(text: item?.notes ?? '');
    _currentImageUrl = item?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _buyingController.dispose();
    _sellingController.dispose();
    _quantityController.dispose();
    _categoryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final pickedFile = await appState.pickImage(source);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  void _showImagePickerSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final appState = Provider.of<AppState>(context, listen: false);
    final name = _nameController.text.trim();
    final buying = double.tryParse(_buyingController.text) ?? 0.0;
    final selling = double.tryParse(_sellingController.text) ?? 0.0;
    final qty = int.tryParse(_quantityController.text) ?? 0;
    final category = _categoryController.text.trim();
    final notes = _notesController.text.trim();

    try {
      if (widget.item == null) {
        // Create new item
        await appState.addNewItem(
          name: name,
          buyingPrice: buying,
          sellingPrice: selling,
          quantity: qty,
          category: category,
          notes: notes,
          imageFile: _selectedImage,
        );
      } else {
        // Update existing item
        await appState.updateExistingItem(
          id: widget.item!.id,
          name: name,
          buyingPrice: buying,
          sellingPrice: selling,
          quantity: qty,
          category: category,
          notes: notes,
          currentImageUrl: _currentImageUrl,
          newImageFile: _selectedImage,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.item == null ? 'Item added successfully' : 'Item updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving item: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.item != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(isEdit ? 'Edit Item' : 'New Item', style: theme.textTheme.titleLarge),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            )
          else
            TextButton(
              onPressed: _saveForm,
              child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image Selector Section
                GestureDetector(
                  onTap: _showImagePickerSourceSheet,
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outline.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: theme.colorScheme.outline.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: _selectedImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.file(_selectedImage!, fit: BoxFit.cover),
                          )
                        : _currentImageUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: _currentImageUrl.startsWith('http')
                                    ? Image.network(_currentImageUrl, fit: BoxFit.cover)
                                    : Image.file(File(_currentImageUrl), fit: BoxFit.cover),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, size: 36, color: theme.colorScheme.outline),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Add Product Image',
                                    style: TextStyle(
                                      color: theme.colorScheme.outline,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                  ),
                ),
                
                const SizedBox(height: 20),

                // Name Field
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Item Name *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter item name';
                    }
                    return null;
                  },
                ),
                
                const SizedBox(height: 16),

                // Category Field
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Category (optional, e.g. Battery, Screen)',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                // Buying and Selling Prices Row
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _buyingController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Buying Price (Rs.) *',
                          prefixText: 'Rs. ',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Required';
                          final num = double.tryParse(val);
                          if (num == null) return 'Invalid';
                          if (num < 0) return 'Must be >= 0';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _sellingController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Selling Price (Rs.) *',
                          prefixText: 'Rs. ',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Required';
                          final num = double.tryParse(val);
                          if (num == null) return 'Invalid';
                          if (num < 0) return 'Must be >= 0';
                          
                          // Check if selling price is less than buying price, warning but allow or block
                          final buyingVal = double.tryParse(_buyingController.text) ?? 0.0;
                          if (num < buyingVal) {
                            return 'Selling < Buying';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),

                // Stock Quantity Field
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity in Stock *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Required';
                    final num = int.tryParse(val);
                    if (num == null) return 'Must be integer';
                    if (num < 0) return 'Cannot be negative';
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Notes Field
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes / Specifications (optional)',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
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
