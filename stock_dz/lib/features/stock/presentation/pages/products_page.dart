import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../../../purchase/presentation/pages/purchase_page.dart';
import '../cubit/products_cubit.dart';
import '../widgets/stock_badge.dart';
import 'add_product_page.dart';

/// Artboard 2 · Produits.
class ProductsPage extends StatelessWidget {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProductsCubit>()..load(),
      child: const _ProductsView(),
    );
  }
}

class _ProductsView extends StatelessWidget {
  const _ProductsView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductsCubit>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produits', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Nouvel achat',
            icon: const Icon(Icons.move_to_inbox_outlined),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchasePage()));
              cubit.load();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ajouter un produit',
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddProductPage()));
          cubit.load();
        },
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<ProductsCubit, ProductsState>(
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un produit ou un code',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: cubit.search,
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _FilterChip('Tous', StockFilter.all, state.filter, cubit.setFilter),
                    _FilterChip('Stock faible', StockFilter.low, state.filter, cubit.setFilter),
                    _FilterChip('Épuisés', StockFilter.out, state.filter, cubit.setFilter),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _ProductList(state)),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip(this.label, this.value, this.selected, this.onSelected);

  final String label;
  final StockFilter value;
  final StockFilter selected;
  final ValueChanged<StockFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = value == selected;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        selectedColor: AppColors.green,
        backgroundColor: AppColors.surface,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: isSelected ? Colors.white : AppColors.ink,
        ),
        shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
        onSelected: (_) => onSelected(value),
      ),
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList(this.state);

  final ProductsState state;

  @override
  Widget build(BuildContext context) {
    if (state.loading) return const LoadingView();
    if (state.error != null) return EmptyView(state.error!);

    final products = state.visible;
    if (products.isEmpty) {
      return EmptyView(state.products.isEmpty
          ? 'Aucun produit pour le moment.\nAppuyez sur + pour ajouter le premier.'
          : 'Aucun produit ne correspond.');
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      itemCount: products.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final product = products[index];
        return AppCard(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.greenTint, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.inventory_2_outlined, color: AppColors.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      'Réf. ${product.barcode} · ${formatMoney(product.salePriceHt)} HT',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              StockBadge(product),
            ],
          ),
        );
      },
    );
  }
}
