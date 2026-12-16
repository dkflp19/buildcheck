import 'package:material_ui/material_ui.dart';

import '../widgets/page_frame.dart';

/// Riot's developer policies require this notice where players can see it.
const legalNotice =
    "BuildCheck isn't endorsed by Riot Games and doesn't reflect the views or "
    'opinions of Riot Games or anyone officially involved in producing or '
    'managing Riot Games properties. Riot Games, and all associated '
    'properties are trademarks or registered trademarks of Riot Games, Inc.';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: PageFrame(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('BuildCheck', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Compare two items for your champion and the enemy team. '
              'BuildCheck explains each option; you decide what to buy.',
            ),
            const SizedBox(height: 16),
            Text('Privacy', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Your account stores only your email address, a password hash '
              'and the comparisons you save, on our Supabase server in the EU. '
              'Your Riot ID is sent to Riot only when you read teams from a '
              'live game, and it is not saved. You can delete your account '
              'and all its data at any time under Account.',
            ),
            const SizedBox(height: 16),
            Text('Data', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Champions, items, runes and images come from Riot Games\' '
              'Data Dragon for the newest patch, and are refreshed when a '
              'new patch is out.',
            ),
            const SizedBox(height: 16),
            Text('Legal notice', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(legalNotice),
          ],
        ),
      ),
    );
  }
}
