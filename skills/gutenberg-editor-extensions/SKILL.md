---
name: gutenberg-editor-extensions
description: Extend the WordPress block editor with SlotFills (PluginSidebar, PluginDocumentSettingPanel, PluginPrePublishPanel, PluginPostPublishPanel, PluginPostStatusInfo, PluginBlockSettingsMenuItem, PluginMoreMenuItem, MainDashboardButton, PluginTemplateSettingPanel, PluginPostExcerpt), JS filters (blocks.registerBlockType, editor.BlockEdit, editor.BlockListBlock, blocks.getSaveElement, blocks.getSaveContent.extraProps), custom RichText formats (registerFormatType), custom Inspector controls, and the @wordpress/components / @wordpress/block-editor toolkits. Use this skill when the user asks to "add a sidebar", "registerPlugin", "extend an existing block", "modify save output", "custom toolbar button", "custom RichText format", "registerFormatType", "InspectorControls de otro bloque", "pre-publish panel", or otherwise needs to plug into the editor UI without registering a brand-new block. Triggers in English and Spanish.
version: 0.1.0
---

# Editor Extensions

Two main categories:

1. **SlotFills + `registerPlugin`** — add UI in predefined regions of the editor (sidebars, panels, prepublish checks).
2. **JS filters** — modify behavior or rendering of someone else's block (yours or core's) without forking it.

Plus a few related techniques: custom RichText formats, custom controls, useEntityProp.

## SlotFills

The editor exposes named slots; your plugin renders fills inside them. Register the plugin once with `registerPlugin`, return all fills from one component.

```jsx
import { registerPlugin } from '@wordpress/plugins';
import {
    PluginSidebar,
    PluginSidebarMoreMenuItem,
    PluginDocumentSettingPanel,
    PluginPrePublishPanel,
    PluginPostPublishPanel,
    PluginPostStatusInfo,
    PluginBlockSettingsMenuItem,
    PluginMoreMenuItem,
    PluginTemplateSettingPanel,
    PluginPostExcerpt,
} from '@wordpress/editor';
import { MainDashboardButton } from '@wordpress/edit-post';
import { PanelBody, ToggleControl, Button } from '@wordpress/components';
import { useEntityProp } from '@wordpress/core-data';
import { useSelect } from '@wordpress/data';
import { __ } from '@wordpress/i18n';
import { admin } from '@wordpress/icons';

const MyPluginUI = () => {
    const postType = useSelect(
        ( select ) => select( 'core/editor' ).getCurrentPostType(),
        []
    );
    const [ meta, setMeta ] = useEntityProp( 'postType', postType, 'meta' );

    return (
        <>
            <PluginSidebarMoreMenuItem target="my-plugin-sidebar" icon="admin-tools">
                { __( 'My plugin', 'my-plugin' ) }
            </PluginSidebarMoreMenuItem>

            <PluginSidebar
                name="my-plugin-sidebar"
                title={ __( 'My plugin', 'my-plugin' ) }
                icon="admin-tools"
            >
                <PanelBody title={ __( 'SEO', 'my-plugin' ) }>
                    <ToggleControl
                        label={ __( 'No-index this page', 'my-plugin' ) }
                        checked={ !! meta?._noindex }
                        onChange={ ( v ) => setMeta( { ...meta, _noindex: v } ) }
                    />
                </PanelBody>
            </PluginSidebar>

            <PluginDocumentSettingPanel
                name="my-plugin-doc-panel"
                title={ __( 'Quick metadata', 'my-plugin' ) }
                className="my-plugin-doc-panel"
            >
                <ToggleControl
                    label={ __( 'Featured', 'my-plugin' ) }
                    checked={ !! meta?._featured }
                    onChange={ ( v ) => setMeta( { ...meta, _featured: v } ) }
                />
            </PluginDocumentSettingPanel>

            <PluginPostStatusInfo>
                <span>{ __( 'Reading time: 5 min', 'my-plugin' ) }</span>
            </PluginPostStatusInfo>

            <PluginPrePublishPanel
                title={ __( 'Pre-publish checks', 'my-plugin' ) }
                initialOpen
            >
                <p>{ __( 'Confirm SEO fields are filled.', 'my-plugin' ) }</p>
            </PluginPrePublishPanel>

            <PluginPostPublishPanel
                title={ __( 'Share', 'my-plugin' ) }
            >
                <Button variant="primary">{ __( 'Share to socials', 'my-plugin' ) }</Button>
            </PluginPostPublishPanel>

            <PluginBlockSettingsMenuItem
                allowedBlocks={ [ 'core/paragraph', 'core/heading' ] }
                icon="edit"
                label={ __( 'Custom action', 'my-plugin' ) }
                onClick={ () => {} }
            />

            <PluginMoreMenuItem icon="welcome-learn-more" onClick={ () => {} }>
                { __( 'Help', 'my-plugin' ) }
            </PluginMoreMenuItem>

            <MainDashboardButton>
                <Button icon="arrow-left-alt2" href="/wp-admin/" />
            </MainDashboardButton>

            <PluginTemplateSettingPanel>
                <p>{ __( 'Template note', 'my-plugin' ) }</p>
            </PluginTemplateSettingPanel>

            <PluginPostExcerpt>
                <p>{ __( 'SEO excerpt note', 'my-plugin' ) }</p>
            </PluginPostExcerpt>
        </>
    );
};

registerPlugin( 'my-plugin', { render: MyPluginUI, icon: 'admin-tools' } );
```

Key SlotFills:

- `PluginSidebar` — full sidebar tab. Pair with `PluginSidebarMoreMenuItem` for the entry in the More menu.
- `PluginDocumentSettingPanel` — panel in the Document tab of the sidebar.
- `PluginPrePublishPanel` / `PluginPostPublishPanel` — show during pre/post publish.
- `PluginPostStatusInfo` — appears next to the post status, useful for badges.
- `PluginBlockSettingsMenuItem` — add an entry to a block's three-dot menu.
- `PluginMoreMenuItem` — entry in the global More menu (top-right).
- `PluginTemplateSettingPanel` — Site Editor template tab panel.
- `PluginPostExcerpt` — extends the excerpt panel.
- `MainDashboardButton` — replaces the W logo in the corner.

## JS filters

`@wordpress/hooks` mirrors PHP's `add_filter`/`add_action`. The block editor exposes hooks at multiple stages.

### `blocks.registerBlockType` — modify a block's metadata

```js
import { addFilter } from '@wordpress/hooks';

addFilter( 'blocks.registerBlockType', 'my-plugin/extend-paragraph', ( settings, name ) => {
    if ( name !== 'core/paragraph' ) return settings;
    return {
        ...settings,
        attributes: {
            ...settings.attributes,
            myField: { type: 'string', default: '' },
        },
    };
} );
```

### `editor.BlockEdit` — wrap a block's `Edit` to add controls

```jsx
import { addFilter } from '@wordpress/hooks';
import { createHigherOrderComponent } from '@wordpress/compose';
import { InspectorControls } from '@wordpress/block-editor';
import { PanelBody, TextControl } from '@wordpress/components';

const withInspector = createHigherOrderComponent( ( BlockEdit ) => ( props ) => {
    if ( props.name !== 'core/paragraph' ) return <BlockEdit { ...props } />;

    return (
        <>
            <BlockEdit { ...props } />
            <InspectorControls>
                <PanelBody title="My panel">
                    <TextControl
                        label="My field"
                        value={ props.attributes.myField }
                        onChange={ ( myField ) => props.setAttributes( { myField } ) }
                    />
                </PanelBody>
            </InspectorControls>
        </>
    );
}, 'withInspector' );

addFilter( 'editor.BlockEdit', 'my-plugin/with-inspector', withInspector );
```

### `editor.BlockListBlock` — wrap the block in the editor canvas

```jsx
import { addFilter } from '@wordpress/hooks';
import { createHigherOrderComponent } from '@wordpress/compose';

const withClass = createHigherOrderComponent( ( BlockListBlock ) => ( props ) => {
    const className = props.attributes?.myField
        ? `${ props.className || '' } has-my-field`
        : props.className;
    return <BlockListBlock { ...props } className={ className } />;
}, 'withClass' );

addFilter( 'editor.BlockListBlock', 'my-plugin/with-class', withClass );
```

### `blocks.getSaveElement` and `blocks.getSaveContent.extraProps`

Modify the saved HTML of static blocks. For static blocks only — dynamic blocks render in PHP.

```js
import { addFilter } from '@wordpress/hooks';
import { cloneElement } from '@wordpress/element';

// Wrap the entire saved tree
addFilter( 'blocks.getSaveElement', 'my-plugin/save-element', ( element, blockType, attributes ) => {
    if ( blockType.name !== 'core/paragraph' ) return element;
    return cloneElement( element, { 'data-my-field': attributes.myField } );
} );

// Add props to the wrapper element only
addFilter( 'blocks.getSaveContent.extraProps', 'my-plugin/save-extra-props',
    ( props, blockType, attributes ) => {
        if ( attributes.myField ) {
            return { ...props, 'data-my-field': attributes.myField };
        }
        return props;
    }
);
```

When you change saved HTML, add a deprecation entry — see `gutenberg-patterns-variations`.

## Custom RichText formats

```jsx
import { registerFormatType, toggleFormat } from '@wordpress/rich-text';
import { RichTextToolbarButton } from '@wordpress/block-editor';

registerFormatType( 'my-plugin/highlight', {
    title:     'Highlight',
    tagName:   'mark',
    className: 'is-highlighted',
    edit: ( { isActive, value, onChange } ) => (
        <RichTextToolbarButton
            icon="admin-customizer"
            title="Highlight"
            isActive={ isActive }
            onClick={ () => onChange( toggleFormat( value, { type: 'my-plugin/highlight' } ) ) }
        />
    ),
} );
```

## Components cheatsheet

`@wordpress/components` highlights — what you'll reach for most often:

- Layout: `Panel`, `PanelBody`, `PanelRow`, `Card`, `CardBody`, `CardHeader`, `Flex`, `FlexBlock`, `FlexItem`, `Grid`, `HStack`, `VStack`, `Spacer`.
- Forms: `ToggleControl`, `CheckboxControl`, `RadioControl`, `RangeControl`, `SelectControl`, `TextControl`, `TextareaControl`, `NumberControl`, `SearchControl`, `FormToggle`, `FormTokenField`, `ComboboxControl`, `CustomSelectControl`.
- Tools panel (group reset-able controls): `ToolsPanel`, `ToolsPanelItem`.
- Color/typography: `ColorPalette`, `ColorPicker`, `GradientPicker`, `FontSizePicker`.
- Boxes/borders: `BoxControl` (`__experimentalBoxControl`), `BorderControl` (`__experimentalBorderControl`), `BorderBoxControl`.
- Feedback: `Notice`, `Snackbar`, `Tooltip`, `Spinner`, `ProgressBar`.
- Modals/popovers: `Modal`, `Popover`, `Dropdown`, `DropdownMenu`, `Guide`.
- Buttons/icons: `Button`, `ButtonGroup`, `ToggleGroupControl`, `ToggleGroupControlOption`, `Icon`.
- Other: `Placeholder`, `DatePicker`, `DateTimePicker`, `Draggable`, `DropZone`, `FocalPointPicker`, `ResizableBox`, `TabPanel`, `Tabs`, `KeyboardShortcuts`.

`@wordpress/block-editor` highlights:

- `useBlockProps`, `useInnerBlocksProps`, `InnerBlocks`.
- `InspectorControls`, `InspectorAdvancedControls`, `BlockControls`.
- `RichText`, `RichTextToolbarButton`.
- `MediaUpload`, `MediaUploadCheck`, `MediaPlaceholder`.
- `URLInput`, `URLInputButton`.
- `PanelColorSettings`, `ContrastChecker`, `ColorPaletteControl`.
- `AlignmentToolbar`, `BlockAlignmentToolbar`.
- `LineHeightControl`, `__experimentalLetterSpacingControl as LetterSpacingControl`.

## ToolsPanel — the right way to group resettable controls

```jsx
import { __experimentalToolsPanel as ToolsPanel,
         __experimentalToolsPanelItem as ToolsPanelItem,
         ColorPalette, RangeControl } from '@wordpress/components';

<ToolsPanel
    label={ __( 'Settings', 'my-plugin' ) }
    resetAll={ () => setAttributes( { color: undefined, size: undefined } ) }
>
    <ToolsPanelItem
        label="Color"
        hasValue={ () => !! attributes.color }
        onDeselect={ () => setAttributes( { color: undefined } ) }
        isShownByDefault
    >
        <ColorPalette value={ attributes.color }
            onChange={ ( color ) => setAttributes( { color } ) } />
    </ToolsPanelItem>

    <ToolsPanelItem
        label="Size"
        hasValue={ () => !! attributes.size }
        onDeselect={ () => setAttributes( { size: undefined } ) }
    >
        <RangeControl value={ attributes.size } min={ 8 } max={ 64 }
            onChange={ ( size ) => setAttributes( { size } ) } />
    </ToolsPanelItem>
</ToolsPanel>
```

`ToolsPanel` is what core uses for color/typography/spacing. Reach for it whenever a panel has multiple optional controls — it gives users a "reset all" affordance.

## useEntityProp / useEntityRecord

For reading and writing core entities (posts, users, taxonomies, settings) without manual REST calls.

```jsx
import { useEntityProp, useEntityRecord } from '@wordpress/core-data';

const [ meta, setMeta ] = useEntityProp( 'postType', 'post', 'meta' );
const { record, isResolving, hasResolved, edit, save } =
    useEntityRecord( 'postType', 'product', productId );
```

`useEntityProp` is great for post meta. `useEntityRecord` gives full record access with edit/save lifecycle.

## Common mistakes

- Mounting `registerPlugin` more than once with the same name → only the last fill is rendered.
- Forgetting `createHigherOrderComponent` when extending `editor.BlockEdit` → React warnings about HOC names; harder to debug.
- Filtering `editor.BlockEdit` for *every* block instead of guarding by `props.name` → inspector clutter on blocks that don't need it.
- Using `cloneElement` on dynamic blocks' `getSaveElement` → no effect; dynamic blocks have no `save` element.
- Adding controls inside `BlockControls` (the toolbar) when they belong in `InspectorControls` (sidebar) → cluttered toolbar.
- Modifying core block attributes globally without bumping the block's `version` → editor's "block invalid" detection trips on existing posts.
