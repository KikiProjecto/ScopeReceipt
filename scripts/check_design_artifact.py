#!/usr/bin/env python3
"""Offline FigCraft structure/export checks. Not pixel, presenter, font or iOS QA."""
from pathlib import Path
from collections import Counter
import datetime
import hashlib
import json
import zipfile
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ARTIFACT = ROOT / 'docs/design/ScopeReceipt-UI.figcraft'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    with zipfile.ZipFile(ARTIFACT) as archive:
        assert archive.testzip() is None
        data = json.loads(archive.read('document.json'))
    assert data['format'] == 'figcraft' and data['version'] == 1
    nodes = data['nodes']
    assert all(str(node['id']) == key for key, node in nodes.items())
    reached = set()

    def descend(identifier, parent=None):
        assert identifier not in reached, ('Duplicate/cyclic ownership', identifier)
        reached.add(identifier)
        node = nodes[str(identifier)]
        assert node.get('parent') == parent
        for child in node.get('children', []):
            descend(child, identifier)

    for page in data['pages']:
        descend(page)
    assert reached == {node['id'] for node in nodes.values()}

    def page_of(node):
        while 'parent' in node:
            node = nodes[str(node['parent'])]
        return node['id']

    def actions(items):
        for action in items:
            yield action
            for block in action.get('blocks', []):
                yield from actions(block.get('actions', []))

    containment_errors, destination_errors, cross_theme = [], [], []
    interactions = 0
    for node in nodes.values():
        if 'parent' in node:
            parent = nodes[str(node['parent'])]
            if parent['type'] != 'page':
                matrix = node.get('transform', [1, 0, 0, 1, 0, 0])
                assert matrix[:4] == [1, 0, 0, 1], ('Unexpected transform; audit must account for it', node['id'])
                x, y = matrix[4:6]
                if (x < -0.5 or y < -0.5 or x + node['width'] > parent['width'] + 0.5
                    or (parent.get('overflow') not in ('vertical', 'both') and y + node['height'] > parent['height'] + 0.5)):
                    containment_errors.append(node['id'])
        for interaction in node.get('interactions', []):
            interactions += 1
            for action in actions(interaction.get('actions', [])):
                if 'dest' not in action:
                    continue
                dest = nodes.get(str(action['dest']))
                if dest is None:
                    destination_errors.append(node['id'])
                elif page_of(node) in (1, 545) and page_of(dest) in (1, 545) and page_of(node) != page_of(dest):
                    cross_theme.append(node['id'])
    assert not containment_errors, containment_errors
    assert not destination_errors, destination_errors
    assert not cross_theme, cross_theme
    for page in (1, 545):
        children = [nodes[str(i)] for i in nodes[str(page)]['children']]
        assert len(children) == 28 and all(x['type'] == 'frame' for x in children)
        assert sorted(int(x['name'][:2]) for x in children) == list(range(1, 29))
        assert all(x['width'] == 393 for x in children)
        for flow in nodes[str(page)]['flows']:
            assert page_of(nodes[str(flow['start'])]) == page
    assert len(nodes['1040']['children']) == 3
    assert nodes['545']['var_modes']['VariableCollectionId:1'].endswith('/mode2')
    for theme in ('light', 'dark'):
        exports = list((ROOT / 'docs/design/exports' / theme).glob('*.png'))
        assert len(exports) == 28
        for node_id in nodes[str(1 if theme == 'light' else 545)]['children']:
            node = nodes[str(node_id)]
            with Image.open(ROOT / f'docs/design/exports/{theme}' / (node['name'] + '.png')) as image:
                assert image.width == round(node['width']) and image.height == round(node['height'])
    assert len(list((ROOT / 'docs/design/exports/adaptive').glob('*.png'))) == 3
    export_paths = sorted((ROOT / 'docs/design/exports').rglob('*.png'))
    result = {
        'checked_at': datetime.datetime.now().astimezone().isoformat(),
        'artifact': str(ARTIFACT), 'sha256': digest(ARTIFACT),
        'method': 'Read-only native ZIP/schema, ownership, untransformed local bounds, interaction targets, theme routes, exported PNG dimensions',
        'pages': len(data['pages']), 'nodes': len(nodes), 'node_types': dict(Counter(x['type'] for x in nodes.values())),
        'light_states': 28, 'dark_states': 28, 'adaptive_specimens': 3,
        'components_page_top_level': len(nodes['2']['children']),
        'variables': len(data['variables']['variables']), 'text_styles': len(data['styles']),
        'interactions': interactions, 'containment_errors': containment_errors,
        'destination_errors': destination_errors, 'cross_theme_routes': cross_theme,
        'scroll_exception': 'Vertical content may exceed a frame only when that parent explicitly has vertical/both overflow. Scroll playback unverified.',
        'native_runtime': 'NOT RUN', 'presenter_playback': 'NOT RUN',
        'font_pixel_accessibility_checks': 'Not established by this script; see separate MCP font report and visual review ledger.',
        'export_hashes': {str(p.relative_to(ROOT)): digest(p) for p in export_paths}}
    (ROOT / 'evidence/ui-review/design-structure-checks.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps({k: v for k, v in result.items() if k != 'export_hashes'}, indent=2))


if __name__ == '__main__':
    main()
