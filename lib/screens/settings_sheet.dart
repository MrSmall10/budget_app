import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/transaction_provider.dart';

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final transactions = Provider.of<TransactionProvider>(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Настройки',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Тема
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: const Text('Тема'),
            trailing: DropdownButton<ThemeMode>(
              value: settings.themeMode,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: ThemeMode.system, child: Text('Системная')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Светлая')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Тёмная')),
              ],
              onChanged: (value) {
                if (value != null) settings.setThemeMode(value);
              },
            ),
          ),
          const Divider(),
          // Акцентный цвет
          ListTile(
            leading: const Icon(Icons.color_lens),
            title: const Text('Акцентный цвет'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildColorChip(Colors.green, settings.accentColor, settings),
                _buildColorChip(Colors.deepPurple, settings.accentColor, settings),
                _buildColorChip(Colors.blue, settings.accentColor, settings),
                _buildColorChip(Colors.orange, settings.accentColor, settings),
                _buildColorChip(Colors.pink, settings.accentColor, settings),
              ],
            ),
          ),
          const Divider(),
          // Сброс данных
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Сбросить все данные'),
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Подтверждение'),
                    content: const Text('Вы уверены, что хотите удалить все транзакции?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Отмена'),
                      ),
                      TextButton(
                        onPressed: () {
                          transactions.deleteAllTransactions();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Удалить'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Сбросить', style: TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildColorChip(Color color, Color currentColor, SettingsProvider settings) {
    final isSelected = color == currentColor;
    return GestureDetector(
      onTap: () => settings.setAccentColor(color),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected ? Border.all(color: Colors.black, width: 2) : null,
        ),
        child: isSelected
            ? const Icon(Icons.check, color: Colors.white, size: 16)
            : null,
      ),
    );
  }
}