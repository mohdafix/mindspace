import sys

with open('lib/core/assistant/ui/component_registry.dart', 'r') as f:
    lines = f.readlines()

build_idx = next(i for i, l in enumerate(lines) if 'static Widget _buildChart' in l)
chart_lines = lines[build_idx:]
lines = lines[:build_idx]

# Check if there is an unclosed bracket or if we need to add one.
# We want to put chart_lines inside ComponentRegistry.
class_end_idx = next(i for i, l in enumerate(lines) if 'class _ChecklistItemWidget' in l)

# class_end_idx - 1 should be the closing bracket of ComponentRegistry
new_lines = lines[:class_end_idx - 1] + chart_lines + lines[class_end_idx - 1:]

with open('lib/core/assistant/ui/component_registry.dart', 'w') as f:
    f.write(''.join(new_lines))
