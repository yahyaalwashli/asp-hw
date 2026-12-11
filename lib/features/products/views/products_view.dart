import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../auth/controllers/auth_controller.dart';
import '../controllers/product_controller.dart';
import '../models/product_model.dart';

class ProductsView extends StatelessWidget {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProductController>();
    final authController = Get.find<AuthController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('إدارة المنتجات (Offline-First)'),
            if (controller.userEmail.isNotEmpty)
              Text(
                controller.userEmail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'مزامنة الآن',
              onPressed: controller.isSyncing.value
                  ? null
                  : () => controller.syncNow(),
              icon: controller.isSyncing.value
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
            ),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => _confirmLogout(context, authController),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductDialog(context, controller),
        icon: const Icon(Icons.add),
        label: const Text('إضافة منتج'),
      ),
      body: Column(
        children: [
          _SyncStatsBar(controller: controller),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.products.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.errorMessage.value != null &&
                  controller.products.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () => controller.syncNow(showFeedback: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.14,
                      ),
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 64,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'تعذر تحميل المنتجات',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        controller.errorMessage.value!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: FilledButton.icon(
                          onPressed: () => controller.syncNow(),
                          icon: const Icon(Icons.refresh),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (controller.products.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () => controller.syncNow(showFeedback: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.14,
                      ),
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 72,
                        color: theme.colorScheme.primary.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد منتجات بعد',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'يمكنك إضافة منتج حتى بدون اتصال بالإنترنت، وسيتم مزامنته تلقائياً عند عودة الاتصال.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.syncNow(showFeedback: true),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: controller.products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final product = controller.products[index];
                    return _ProductCard(
                      product: product,
                      onEdit: () => _showProductDialog(
                        context,
                        controller,
                        existing: product,
                      ),
                      onDelete: () =>
                          _showDualDeleteDialog(context, controller, product),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showProductDialog(
    BuildContext context,
    ProductController controller, {
    ProductModel? existing,
  }) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toString() : '',
    );
    final qtyCtrl = TextEditingController(
      text: existing != null ? existing.quantity.toString() : '',
    );

    final isEdit = existing != null;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isEdit ? 'تعديل المنتج' : 'إضافة منتج جديد'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم المنتج',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'الوصف (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'السعر',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed < 0) {
                      return 'أدخل سعراً صحيحاً';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'الكمية',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final parsed = int.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed < 0) {
                      return 'أدخل كمية صحيحة';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          Obx(
            () => FilledButton(
              onPressed: controller.isSubmitting.value
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;

                      final price = double.parse(priceCtrl.text.trim());
                      final qty = int.parse(qtyCtrl.text.trim());

                      final ok = isEdit
                          ? await controller.updateProduct(
                              previous: existing,
                              name: nameCtrl.text,
                              description: descCtrl.text,
                              price: price,
                              quantity: qty,
                            )
                          : await controller.createProduct(
                              name: nameCtrl.text,
                              description: descCtrl.text,
                              price: price,
                              quantity: qty,
                            );

                      if (ok && dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    },
              child: controller.isSubmitting.value
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(isEdit ? 'حفظ التعديلات' : 'إضافة'),
            ),
          ),
        ],
      ),
    );
  }

  /// Dual Delete Dialog: Local-Only vs Permanent Delete (Phone + Server)
  void _showDualDeleteDialog(
    BuildContext context,
    ProductController controller,
    ProductModel product,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: Colors.red),
            SizedBox(width: 8),
            Expanded(child: Text('خيارات الحذف المزدوج')),
          ],
        ),
        content: Text(
          'كيف تريد حذف المنتج "${product.name}"؟\n\n'
          '• إزالة من الهاتف فقط: يحذف النسخة المحلية ويبقى في الخادم.\n'
          '• حذف نهائي: يحذفه من الهاتف ومن الخادم (أو يجدوله عند عودة الإنترنت).',
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await controller.deleteLocalOnly(product);
            },
            icon: const Icon(Icons.phone_android_rounded, size: 18),
            label: const Text('من الهاتف فقط'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await controller.deleteEverywhere(product);
            },
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthController authController) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد تسجيل الخروج من حسابك؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              authController.logout();
            },
            child: const Text('خروج'),
          ),
        ],
      ),
    );
  }
}

class _SyncStatsBar extends StatelessWidget {
  final ProductController controller;

  const _SyncStatsBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Obx(() {
      final total = controller.totalCount;
      final synced = controller.syncedCount;
      final pending = controller.pendingCount;

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _StatPill(
              icon: Icons.storage_rounded,
              label: controller.storageEngineName,
              color: theme.colorScheme.primary,
            ),
            _StatPill(
              icon: Icons.list_alt_rounded,
              label: 'الكل: $total',
              color: Colors.blueGrey.shade700,
            ),
            _StatPill(
              icon: Icons.check_circle_outline,
              label: 'متزامن: $synced',
              color: Colors.green.shade700,
            ),
            _StatPill(
              icon: Icons.schedule_rounded,
              label: 'معلّق: $pending',
              color: pending > 0 ? Colors.amber.shade800 : Colors.grey.shade600,
            ),
          ],
        ),
      );
    });
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = _syncBadgeSpec(product.syncStatus);

    return Card(
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: badge.color.withValues(alpha: 0.15),
          child: Icon(badge.icon, color: badge.color, size: 22),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                product.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badge.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: badge.color.withValues(alpha: 0.5)),
              ),
              child: Text(
                badge.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: badge.color,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (product.description != null &&
                product.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                product.description!,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('السعر: ${product.price.toStringAsFixed(2)}'),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('الكمية: ${product.quantity}'),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (action) {
            if (action == 'edit') {
              onEdit();
            } else if (action == 'delete') {
              onDelete();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 20),
                  SizedBox(width: 8),
                  Text('تعديل'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  SizedBox(width: 8),
                  Text('حذف', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  ({String label, Color color, IconData icon}) _syncBadgeSpec(
    SyncStatus status,
  ) {
    return switch (status) {
      SyncStatus.synced => (
          label: 'متزامن',
          color: Colors.green.shade700,
          icon: Icons.cloud_done_rounded,
        ),
      SyncStatus.pendingCreate => (
          label: 'جديد - معلّق',
          color: Colors.blue.shade700,
          icon: Icons.cloud_upload_rounded,
        ),
      SyncStatus.pendingUpdate => (
          label: 'تعديل - معلّق',
          color: Colors.amber.shade800,
          icon: Icons.edit_notifications_rounded,
        ),
      SyncStatus.pendingDelete => (
          label: 'حذف - معلّق',
          color: Colors.red.shade700,
          icon: Icons.delete_sweep_rounded,
        ),
    };
  }
}
