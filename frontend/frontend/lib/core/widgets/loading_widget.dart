import 'package:flutter/material.dart';
import '../../app/theme/lg_tokens.dart';

class LoadingWidget extends StatelessWidget {
  final String? message;

  const LoadingWidget({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                valueColor: AlwaysStoppedAnimation<Color>(lg.accentStrong),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(message!, style: LgText.callout(lg)),
            ],
          ],
        ),
      ),
    );
  }
}
