
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {} $ :default
    {} (:init-fn 'app.main/main!) (:reload-fn 'app.main/reload!) (:target :browser)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.types/Op
  :files $ {}
    'app.comp.code $ %{} 'FileEntry
      :defs $ {}
        'child-modes $ %{} 'CodeEntry
          :doc "|Layout of each child, as the Calcit editor decides it: leaves are inline; a list with more than 6 items or any nested list is a block; otherwise it follows the previous sibling, staying inline after inline items and turning into a block once lists start to nest."
          :code $ quote $ defn child-modes (items)
            let
                many? $ fn (x size)
                  fn-type $ Fn CirruNode Number $ -> Bool
                  match x
                    (String _) false
                    (List xs)
                      or
                        > (.len xs) size
                        .any? xs $ fn (y)
                          match y
                            (String _) false
                            (List _) true
              .rest $ foldl items ([] :inline)
                fn (acc child)
                  let
                      prev $ .unwrap-or (.last acc) :inline
                      mode $ match child
                        (String _) :inline
                        (List _)
                          cond
                              many? child 6
                              , :block
                            (= prev :inline) :inline-block
                            (= prev :inline-block)
                              if (many? child 2) :block :inline-block
                            true :block
                    .concat acc $ [] mode
          :schema $ quote $ Fn (List CirruNode)
            -> $ List Tag
          :tests $ [] $ %{} 'TestEntry (:name |editor-layout-modes)
            :code $ quote $ do
              assert= ([] :inline :inline :inline-block)
                child-modes $ [] |defn |f $ [] |a |b
              assert= ([] :inline :block :block)
                child-modes $ [] |let
                  [] $ [] |a |1
                  [] |+ |a |1
              assert= ([] :inline :block)
                child-modes $ [] |do $ [] |a |b |c |d |e |f |g
        'comp-code $ %{} 'CodeEntry
          :doc "|Source of one definition as nested blocks; hover shows inferred types, clicking a resolved symbol opens it in the next panel."
          :code $ quote $ defcomp comp-code (ctx code)
            div
              {} $ :class-name style-code
              render-expr ctx (code->tree code) ([]) false :block false
          :schema $ quote $ Fn app.types/CodeCtx CirruNode (-> respo.schema/Component)
        'leaf-class $ %{} 'CodeEntry
          :doc "|Syntax colour of a leaf by its text, following the Calcit editor: call heads, tags, strings, numbers and literals."
          :code $ quote $ defn leaf-class (leaf head?)
            cond
                or (.starts-with? leaf ||) (.starts-with? leaf "|\"")
                , style-string
              (.starts-with? leaf |:) style-tag
              (includes? (#{} |true |false |nil |&unit) leaf)
                , style-literal
              (.includes? |0123456789 (.unwrap-or (.first leaf) |))
                , style-number
              (and (.starts-with? leaf |-) (.includes? |0123456789 (.unwrap-or (.get leaf 1) |)))
                , style-number
              head? style-head
              true style-plain
          :schema $ quote $ Fn String Bool (-> String)
        'leaf-type $ %{} 'CodeEntry
          :doc "|Type shown for a leaf: the type recorded at its path, else the type of the definition it names (`macro` for macros), else for a method head the receiver's type."
          :code $ quote $ defn leaf-type (ctx leaf path target threaded?)
            let
                recorded $ .get (:types ctx) (path-key path)
                last-idx $ .unwrap-or (.last path) -1
              match recorded
                (:some _) recorded
                (:none)
                  match target
                    (:some target-id)
                      let
                          parts $ split-id target-id
                        -> (:namespaces ctx)
                          .get $ .unwrap-or (.get parts 0) |
                          .and-then $ fn (ns-info)
                            .get (:defs ns-info)
                              .unwrap-or (.get parts 1) |
                          .and-then $ fn (info)
                            cond
                                or
                                  = (:head info) |defmacro
                                  = (:kind info) |macro
                                Some |macro
                              (= (:kind info) |syntax)
                                Some |syntax
                              true $ match (:type info)
                                (:some t) (Some t)
                                (:none) (:schema info)
                    (:none)
                      if
                        and (.starts-with? leaf |.) (= last-idx 0) (not threaded?)
                        -> (:types ctx)
                          .get $ path-key $ .concat (.butlast path) ([] 1)
                          .map $ fn (receiver) (str "|method on " receiver)
                        , None
          :schema $ quote $ Fn app.types/CodeCtx String (List Number) (Option String) Bool
            -> $ Option String
        'long-leaf-length $ %{} 'CodeEntry
          :doc "|Leaves longer than this are long text: strings become text blocks, other leaves are cut with an ellipsis."
          :code $ quote $ def long-leaf-length 48
          :schema $ quote Number
        'path-key $ %{} 'CodeEntry
          :doc "|Dotted path, the same coordinates as `calcit query type-at --path`."
          :code $ quote $ defn path-key (path)
            .join-string
              .map path $ fn (x) (str x)
              , |.
          :schema $ quote $ Fn (List Number) (-> String)
        'render-expr $ %{} 'CodeEntry
          :doc "|Renders a Cirru tree node at `path`, laid out like the Calcit editor's code tree: short lists sit inline with a bottom rule, long or nested ones become blocks with a left guide, and the last list continues the line. `threaded?` marks a step of a threading form such as `->`, whose receiver is not written inside it; a step hands the flag to its head leaf."
          :code $ quote $ defn render-expr (ctx tree path threaded? mode tail?)
            match tree
              (String text) (render-leaf ctx text path threaded?)
              (List items)
                let
                    t $ .get (:types ctx) (path-key path)
                    threading? $ match (.first items)
                      (:some head) (threading-head? head)
                      (:none) false
                    modes $ child-modes items
                    last-idx $ dec $ .len items
                  keyed->
                    {}
                      :class-name $ str-spaced style-expr
                        cond
                            .empty? items
                            , style-expr-void
                          tail? style-tail
                          (and (not= mode :block) (> (.len items) 0))
                            , style-simple
                          true |
                        if (.some? t) style-typed |
                      :title $ .unwrap-or t |
                    .map-indexed items $ fn (idx child)
                      keyed-element idx $ render-expr ctx child
                        .concat path $ [] idx
                        if (= idx 0) threaded? $ and threading? $ > idx 1
                        .unwrap-or (.get modes idx) :inline
                        and (= idx last-idx) (> idx 0)
                          match child
                            (String _) false
                            (List _) true
          :schema $ quote $ Fn app.types/CodeCtx CirruNode (List Number) Bool Tag Bool (-> respo.schema/Element)
        'render-leaf $ %{} 'CodeEntry
          :doc "|A leaf with its inferred type; symbols that resolve to a definition are links."
          :code $ quote $ defn render-leaf (ctx leaf path threaded?)
            let
                target $ if (symbol-leaf? leaf)
                  resolve-with (:namespaces ctx) (:imports ctx) (:ns-info ctx) leaf
                  , None
                t $ leaf-type ctx leaf path target threaded?
                long? $ > (.len leaf) long-leaf-length
              if (text-block? leaf) (render-text-block leaf t)
                let
                    linked? $ match target
                      (:some id)
                        not= id $ :self ctx
                      (:none) false
                    class-name $ str-spaced style-leaf
                      leaf-class leaf $ = 0 $ .unwrap-or (.last path) -1
                      if linked? style-link |
                      if
                        and (.some? t)
                          .includes? (.unwrap-or t |) |Dynamic
                        , style-typed-dynamic |
                      if (.some? t) style-typed |
                    label-el $ span $ {} (:inner-text leaf)
                      :class-name $ if long? style-leaf-long |
                    type-el $ if
                      and (:inline-types? ctx) (.some? t)
                      span $ {} (:class-name style-inline-type)
                        :inner-text $ .unwrap-or t |
                      span $ {}
                  if linked?
                    span
                      {} (:class-name class-name)
                        :data-tip $ str
                          if long? (str leaf &newline) |
                          .unwrap-or target |
                          if (.some? t)
                            str "| · " $ .unwrap-or t |
                            , |
                        :on-click $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn Op $ -> Unit
                            -> Unit
                          match target
                            (:some target-id)
                              d! $ Op :open (:next-idx ctx) target-id
                            (:none) &unit
                      , label-el type-el
                    if
                      or (.some? t) long?
                      span
                        {} (:class-name class-name)
                          :data-tip $ str (if long? leaf |)
                            if
                              and long? $ .some? t
                              , &newline |
                            .unwrap-or t |
                        , label-el type-el
                      span
                        {} $ :class-name class-name
                        , label-el type-el
          :schema $ quote $ Fn app.types/CodeCtx String (List Number) Bool (-> respo.schema/Element)
        'render-text-block $ %{} 'CodeEntry
          :doc "|Long or multi-line string as its own block: wrapped, with a line and character count and its inferred type, scrolling past 16 lines."
          :code $ quote $ defn render-text-block (leaf t)
            let
                text $ .slice leaf 1 None
                lines $ .len $ .split text &newline
              div
                {} $ :class-name style-text-block
                div $ {} (:class-name style-text-meta)
                  :inner-text $ str "|text · " lines
                    if (= lines 1) "| line · " "| lines · "
                    .len text
                    , "| chars" $ match t
                      (:some type-text) (str "| · " type-text)
                      (:none) |
                div $ {} (:class-name style-text-body) (:inner-text text)
          :schema $ quote $ Fn String (Option String) (-> respo.schema/Element)
        'style-code $ %{} 'CodeEntry
          :code $ quote $ defstyle style-code
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 13) (:line-height |22px) (:color "|var(--code-plain)") (:padding "|4px 0 8px")
          :schema $ quote String
        'style-expr $ %{} 'CodeEntry
          :code $ quote $ defstyle style-expr
            {}
              |& $ {} (:display :block) (:min-height 22) (:margin "|0 0 2px 8px") (:padding-left 10) (:border-left "|1px solid var(--code-guide)") (:border-radius |8px)
                :transition "|background-color var(--ease), border-color var(--ease)"
              |&:hover $ {} (:background-color "|var(--accent-soft)") (:border-color "|var(--accent)")
              "|&:has([class*=style-expr]:hover)" $ {} (:background-color :transparent) (:border-color "|var(--code-guide)")
          :schema $ quote String
        'style-expr-void $ %{} 'CodeEntry
          :code $ quote $ defstyle style-expr-void
            {} $ |& $ {} (:display :inline-block) (:vertical-align :top) (:width 18) (:height 16) (:min-height 16) (:margin "|3px 4px 0") (:padding 0) (:border-left :none) (:border-bottom "|1px solid var(--code-guide)") (:border-radius |6px)
          :schema $ quote String
        'style-head $ %{} 'CodeEntry
          :code $ quote $ defstyle style-head
            {} $ |& $ {} (:color "|var(--code-head)")
          :schema $ quote String
        'style-inline-type $ %{} 'CodeEntry
          :code $ quote $ defstyle style-inline-type
            {}
              |& $ {} (:color "|var(--type)") (:font-size 11) (:margin-left 2) (:opacity |0.85) (:max-width |28em) (:overflow :hidden) (:text-overflow :ellipsis) (:display :inline-block) (:vertical-align :bottom)
              |&::before $ {} (:content "|\": \"") (:color "|var(--text-3)")
          :schema $ quote String
        'style-leaf $ %{} 'CodeEntry
          :code $ quote $ defstyle style-leaf
            {}
              |& $ {} (:display :inline-block) (:height 22) (:line-height |22px) (:padding "|0 4px") (:margin "|0 1px") (:border-radius |4px) (:white-space :pre) (:transition "|background-color var(--ease)")
              |&:hover $ {} $ :background-color "|var(--surface-2)"
          :schema $ quote String
        'style-leaf-long $ %{} 'CodeEntry
          :code $ quote $ defstyle style-leaf-long
            {} $ |& $ {} (:display :inline-block) (:max-width |26em) (:overflow :hidden) (:text-overflow :ellipsis) (:vertical-align :top)
          :schema $ quote String
        'style-link $ %{} 'CodeEntry
          :code $ quote $ defstyle style-link
            {}
              |& $ {} $ :cursor :pointer
              "|&:not([class*=style-head])" $ {} $ :color "|var(--accent)"
              |&:hover $ {} $ :text-decoration :underline
          :schema $ quote String
        'style-literal $ %{} 'CodeEntry
          :code $ quote $ defstyle style-literal
            {} $ |& $ {} (:color "|var(--code-literal)")
          :schema $ quote String
        'style-number $ %{} 'CodeEntry
          :code $ quote $ defstyle style-number
            {} $ |& $ {} (:color "|var(--code-number)")
          :schema $ quote String
        'style-plain $ %{} 'CodeEntry
          :code $ quote $ defstyle style-plain
            {} $ |& $ {} (:color "|var(--code-plain)")
          :schema $ quote String
        'style-simple $ %{} 'CodeEntry
          :code $ quote $ defstyle style-simple
            {}
              |& $ {} (:display :inline-block) (:vertical-align :top) (:margin "|0 2px 2px 6px") (:padding "|0 6px") (:min-width 28) (:border-left :none) (:border-bottom "|1px solid var(--code-guide)") (:border-radius |6px)
              |&:hover $ {} $ :border-color "|var(--accent)"
          :schema $ quote String
        'style-string $ %{} 'CodeEntry
          :code $ quote $ defstyle style-string
            {} $ |& $ {} (:color "|var(--code-string)")
          :schema $ quote String
        'style-tag $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tag
            {} $ |& $ {} (:color "|var(--code-tag)")
          :schema $ quote String
        'style-tail $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tail
            {} $ |& $ {} (:display :inline-block) (:vertical-align :top) (:margin-left 4)
          :schema $ quote String
        'style-text-block $ %{} 'CodeEntry
          :code $ quote $ defstyle style-text-block
            {} $ |& $ {} (:display :block) (:margin "|2px 8px 4px 2px") (:padding "|4px 10px 6px") (:border-left "|2px solid var(--code-string)") (:border-radius "|0 var(--radius) var(--radius) 0")
              :background-color "|color-mix(in srgb, var(--code-string) 7%, transparent)"
              :max-width |44em
          :schema $ quote String
        'style-text-body $ %{} 'CodeEntry
          :code $ quote $ defstyle style-text-body
            {} $ |& $ {} (:font-size 12) (:line-height |18px) (:color "|var(--code-string)") (:white-space :pre-wrap) (:overflow-wrap :anywhere) (:max-height "|calc(18px * 16)") (:overflow :auto)
          :schema $ quote String
        'style-text-meta $ %{} 'CodeEntry
          :code $ quote $ defstyle style-text-meta
            {} $ |& $ {} (:font-family "|var(--font-ui)") (:font-size 10) (:line-height |16px) (:color "|var(--text-2)") (:user-select :none)
          :schema $ quote String
        'style-typed $ %{} 'CodeEntry
          :code $ quote $ defstyle style-typed
            {} $ |& $ {} (:text-decoration-line :underline) (:text-decoration-style :dotted)
              :text-decoration-color "|color-mix(in srgb, var(--type) 55%, transparent)"
              :text-underline-offset |3px
          :schema $ quote String
        'style-typed-dynamic $ %{} 'CodeEntry
          :code $ quote $ defstyle style-typed-dynamic
            {} $ |& $ {} (:text-decoration-color "|var(--dynamic)")
          :schema $ quote String
        'symbol-leaf? $ %{} 'CodeEntry
          :doc "|Leaves that may name a definition: not strings, tags, numbers or quoted symbols."
          :code $ quote $ defn symbol-leaf? (leaf)
            not $ or (.empty? leaf) (.starts-with? leaf ||) (.starts-with? leaf |:) (.starts-with? leaf "|\"") (.starts-with? leaf |')
              .includes? |0123456789 $ .unwrap-or (.first leaf) |
          :schema $ quote $ Fn String (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |symbol-leaves)
            :code $ quote $ do
              assert= true $ symbol-leaf? |respo.core/div
              assert= false $ symbol-leaf? "|\"|text"
              assert= false $ symbol-leaf? |:tag
              assert= false $ symbol-leaf? |12
              assert= true $ symbol-leaf? |render-app!
        'text-block? $ %{} 'CodeEntry
          :doc "|A string leaf that spans lines or is too long to read inline."
          :code $ quote $ defn text-block? (leaf)
            and
              or (.starts-with? leaf ||) (.starts-with? leaf "|\"")
              or (.includes? leaf &newline)
                > (.len leaf) long-leaf-length
          :schema $ quote $ Fn String (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |text-blocks)
            :code $ quote $ do
              assert= true $ text-block? "||line one\nline two"
              assert= false $ text-block? ||short
              assert= false $ text-block? |a-very-long-symbol-name-that-goes-on-and-on-without-end-really
        'threading-head? $ %{} 'CodeEntry
          :doc "|Whether a list head is a threading macro, which passes the previous value into each later step."
          :code $ quote $ defn threading-head? (head)
            match head
              (String text)
                .includes? (#{} |-> |->> |%-> |->% |cond-> |some->) text
              (List _) false
          :schema $ quote $ Fn CirruNode (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |threading-heads)
            :code $ quote $ do
              assert= true $ threading-head? |->
              assert= false $ threading-head? |let
              assert= false $ threading-head? $ [] |->
      :ns $ %{} 'NsEntry (:doc "|Rendering definition source with types.")
        :code $ quote $ ns app.comp.code
          :require
            respo.core :refer $ defcomp div span <> keyed-> keyed-element
            respo.css :refer $ defstyle
            app.types :refer $ Op
            app.program :refer $ code->tree resolve-with split-id
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'case-view $ %{} 'CodeEntry
          :doc "|Picks the element for the current view; the code panels are the fallback."
          :code $ quote $ defn case-view (view tree sunburst panels)
            cond
                = view :tree
                , tree
              (= view :sunburst) sunburst
              true panels
          :schema $ quote $ Fn Tag respo.schema/Component respo.schema/Component respo.schema/NodeValue (-> respo.schema/NodeValue)
        'comp-breadcrumb $ %{} 'CodeEntry
          :doc "|The open panels as a path; clicking a step closes the panels after it."
          :code $ quote $ defcomp comp-breadcrumb (stack active)
            keyed->
              {} $ :class-name style-crumbs
              .map-indexed stack $ fn (idx id)
                keyed-element idx $ span $ {}
                  :class-name $ str-spaced style-crumb $ if (= idx active) style-crumb-active |
                  :title id
                  :inner-text $ str
                    if (= idx 0) | "|› "
                    .unwrap-or
                      .get (split-id id) 1
                      , id
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :truncate idx
          :schema $ quote $ Fn (List String) Number (-> respo.schema/Component)
        'comp-code-panels $ %{} 'CodeEntry
          :code $ quote $ defn comp-code-panels (store program)
            let
                prefs $ :prefs store
              if
                .empty? $ :stack prefs
                comp-empty-stack
                keyed->
                  {} $ :class-name style-panels
                  .map-indexed (:stack prefs)
                    fn (idx id)
                      keyed-component (str idx |: id)
                        comp-panel program idx id
                          .includes? (:changed store) id
                          :inline-types? prefs
                          = idx $ :active store
                          .includes? (:collapsed store) id
          :schema $ quote $ Fn app.types/Store app.types/Program (-> respo.schema/NodeValue) (:features :state)
        'comp-container $ %{} 'CodeEntry
          :doc "|Root layout: navigation, toolbar, the current view and the status bar."
          :code $ quote $ defcomp comp-container (store)
            let
                prefs $ :prefs store
              div
                {} $ :class-name $ str-spaced css/global style-app
                match (:program store)
                  (:some program)
                    if (:nav-hidden? prefs) (comp-empty)
                      comp-nav program prefs (:changed store) (:ns-toggled store) (:side-toggled store)
                  (:none) (comp-empty)
                div
                  {} $ :class-name style-main
                  comp-toolbar store
                  match (:program store)
                    (:some program) (comp-mode-banner program)
                    (:none) (comp-empty)
                  match (:error store)
                    (:some message)
                      div
                        {} $ :class-name style-error
                        <> message
                    (:none)
                      span $ {}
                  match (:program store)
                    (:some program)
                      case-view (:view prefs)
                        comp-call-tree program prefs (:expanded store) (:tree-root store)
                        comp-sunburst program prefs (:tree-root store) (:sun-mode store)
                        comp-code-panels store program
                    (:none)
                      match (:loading store)
                        (:some file-name) (comp-skeleton file-name)
                        (:none)
                          comp-welcome $ :remote-input store
                  match (:program store)
                    (:some program)
                      if (:prompt-open? prefs)
                        comp-prompt
                          compose-prompt program prefs $ :file-name store
                          , prefs $ :copied-at store
                        comp-empty
                    (:none) (comp-empty)
                  comp-statusbar store
                match (:program store)
                  (:some program)
                    match (:palette store)
                      (:some query)
                        comp-palette program query $ :palette-idx store
                      (:none) (comp-empty)
                  (:none) (comp-empty)
          :schema $ quote $ Fn app.types/Store (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-empty $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-empty ()
            span $ {}
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-empty-stack $ %{} 'CodeEntry (:doc "|Shown when no panel is open.")
          :code $ quote $ defcomp comp-empty-stack ()
            div
              {} $ :class-name style-empty
              div
                {} $ :class-name style-empty-title
                <> "|No definition open"
              div
                {} $ :class-name style-empty-hint
                <> "|Pick one on the left, or press ⌘K to search."
              span $ {} (:class-name style-secondary) (:inner-text "|Search definitions")
                :on-click $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn Op $ -> Unit
                    -> Unit
                  d! $ Op :palette-open
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-mode-banner $ %{} 'CodeEntry
          :doc "|Subtle banner shown in Snapshot mode explaining the difference from full IR mode."
          :code $ quote $ defcomp comp-mode-banner (program)
            if
              = :ir $ :format program
              span $ {}
              div
                {} $ :class-name style-mode-banner
                span $ {} (:class-name style-mode-badge-snapshot) (:inner-text "|Snapshot mode")
                span $ {} $ :inner-text "|Source, docs, declared schemas, tests, project deps · Run"
                span $ {} (:class-name style-mode-code) (:inner-text "|calcit calcit.cirru ir --sources-only")
                span $ {} $ :inner-text "|for full inferred types."
          :schema $ quote $ Fn app.types/Program (-> respo.schema/Component)
        'comp-palette $ %{} 'CodeEntry
          :doc "|Quick open: fuzzy search over definitions. Enter opens from here, Shift+Enter adds to the right, Esc closes."
          :code $ quote $ defcomp comp-palette (program query idx)
            let
                results $ search-defs program query 40
                current $ if (.empty? results) 0 $ if
                  >= idx $ .len results
                  dec $ .len results
                  , idx
              div
                {} (:class-name style-palette-mask)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :palette-close
                div
                  {} (:class-name style-palette)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      , &unit
                  input $ {} (:class-name style-palette-input) (:value query) (:id |palette-input) (:placeholder "|Go to definition…")
                    :on-input $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :palette-query $ event-value e
                    :on-keydown $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      let
                          info $ keyboard-info e
                          key $ :key info
                        cond
                            = key |ArrowDown
                            d! $ Op :palette-move 1
                          (= key |ArrowUp)
                            d! $ Op :palette-move -1
                          (= key |Enter)
                            match (.get results current)
                              (:some id)
                                do
                                  d! $ Op :palette-close
                                  d! $ if (:shift? info) (Op :append id) (Op :focus id)
                              (:none) &unit
                          true &unit
                  keyed->
                    {} $ :class-name style-palette-list
                    .map-indexed results $ fn (i id)
                      let
                          parts $ split-id id
                        keyed-element id $ div
                          {}
                            :class-name $ str-spaced style-palette-item $ if (= i current) style-palette-current |
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn Op $ -> Unit
                                -> Unit
                              d! $ Op :palette-close
                              d! $ Op :focus id
                          span $ {} (:class-name style-palette-name)
                            :inner-text $ .unwrap-or (.get parts 1) id
                          span $ {} (:class-name style-palette-ns)
                            :inner-text $ .unwrap-or (.get parts 0) |
                  div
                    {} $ :class-name style-palette-hint
                    <> "|↑↓ select · Enter open · Shift+Enter add to the right · Esc close"
          :schema $ quote $ Fn app.types/Program String Number (-> respo.schema/Component)
        'comp-remote-input $ %{} 'CodeEntry
          :doc "|Input and action button for loading a GitHub repo or raw calcit.cirru URL."
          :code $ quote $ defcomp comp-remote-input (remote-input compact?)
            div
              {} $ :class-name $ if compact? style-remote-compact style-remote-form
              input $ {}
                :class-name $ if compact? style-remote-compact-input style-remote-input
                :value remote-input
                :placeholder $ if compact? "|owner/repo or raw URL" "|owner/repo, owner/repo@ref, or raw URL"
                :on-input $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn Op $ -> Unit
                    -> Unit
                  d! $ Op :remote-input $ event-value e
                :on-keydown $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn Op $ -> Unit
                    -> Unit
                  let
                      info $ keyboard-info e
                    if
                      = (:key info) |Enter
                      load-remote! remote-input d!
                      , &unit
              span $ {}
                :class-name $ if compact? style-status-button style-secondary
                :inner-text $ if compact? |Load "|Load URL"
                :title "|Load calcit.cirru from GitHub repo or raw URL"
                :on-click $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn Op $ -> Unit
                    -> Unit
                  load-remote! remote-input d!
          :schema $ quote $ Fn String Bool (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-skeleton $ %{} 'CodeEntry (:doc "|Placeholder panels while a file is being read.")
          :code $ quote $ defcomp comp-skeleton (file-name)
            div
              {} $ :class-name style-panels
              div
                {} $ :class-name style-skeleton-panel
                div $ {} (:class-name style-skeleton-line)
                  :style $ {} (:width |40%) (:height 18)
                div $ {} (:class-name style-skeleton-line)
                  :style $ {} $ :width |70%
                div $ {} (:class-name style-skeleton-line)
                  :style $ {} $ :width |55%
                div $ {} (:class-name style-skeleton-line)
                  :style $ {} $ :width |80%
                div $ {} (:class-name style-skeleton-line)
                  :style $ {} $ :width |62%
                div $ {} (:class-name style-skeleton-line)
                  :style $ {} $ :width |35%
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'comp-statusbar $ %{} 'CodeEntry
          :doc "|File actions, file facts and shortcut hints along the bottom edge."
          :code $ quote $ defcomp comp-statusbar (store)
            div
              {} $ :class-name style-statusbar
              span
                {} $ :class-name style-status-button
                <> "|Open file…"
                input $ {} (:type |file) (:accept |.cirru) (:class-name style-file-input) (:on-change on-file-change)
              comp-watch store
              comp-remote-input (:remote-input store) true
              match (:loading store)
                (:some file-name)
                  span
                    {} $ :class-name style-status-text
                    span $ {} $ :class-name style-spinner
                    <> $ str "|Reading " file-name "|…"
                (:none)
                  span $ {}
              match (:program store)
                (:some program)
                  span $ {}
                    :class-name $ if
                      = :ir $ :format program
                      , style-mode-badge-ir style-mode-badge-snapshot
                    :inner-text $ if
                      = :ir $ :format program
                      , "|IR mode" "|Snapshot mode"
                    :title $ if
                      = :ir $ :format program
                      , "|Full inferred types + core/dep namespaces" "|Source, docs, declared schemas, tests, project deps"
                (:none)
                  span $ {}
              match (:program store)
                (:some program)
                  span $ {} (:class-name style-status-text)
                    :inner-text $ str (:file-name store) "| · " (:package program)
                      if
                        = :ir $ :format program
                        str "| · Calcit " $ :calcit-version program
                        , "| · declared schemas only"
                (:none)
                  span $ {}
              if
                .empty? $ :changed store
                span $ {}
                span $ {} (:class-name style-updated) (:title "|Clear the updated marks")
                  :inner-text $ str
                    .len $ :changed store
                    , "| updated ×"
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :clear-changed
              span $ {} (:class-name style-status-hint)
                :inner-text "|⌘K search · Alt+← back · Esc close panel · [ ] switch panel · ⌘B sidebar"
          :schema $ quote $ Fn app.types/Store (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-toolbar $ %{} 'CodeEntry
          :doc "|Views, the breadcrumb of open panels, and reading switches."
          :code $ quote $ defcomp comp-toolbar (store)
            let
                prefs $ :prefs store
              div
                {} $ :class-name style-toolbar
                span $ {} (:class-name style-icon-button) (:inner-text "|☰") (:title "|Toggle sidebar (⌘B)")
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :toggle-nav
                span $ {} (:class-name style-icon-button) (:inner-text "|←") (:title "|Back (Alt+←)")
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :back
                span $ {} (:class-name style-icon-button) (:inner-text "|→") (:title "|Forward (Alt+→)")
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :forward
                comp-view-tabs $ :view prefs
                comp-breadcrumb (:stack prefs) (:active store)
                span $ {} (:class-name style-search) (:inner-text "|Search definitions  ⌘K")
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :palette-open
                span $ {} (:inner-text |Prompt)
                  :class-name $ str-spaced style-tab $ if (:prompt-open? prefs) style-tab-active |
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :toggle-prompt
                span $ {} (:inner-text |Types) (:title "|Inline types (T)")
                  :class-name $ str-spaced style-tab $ if (:inline-types? prefs) style-tab-active |
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :toggle-inline-types
          :schema $ quote $ Fn app.types/Store (-> respo.schema/Component)
        'comp-view-tabs $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-view-tabs (view)
            keyed->
              {} $ :class-name style-tabs
              .map
                [] (app.types/ViewTab :tag :code :label |Code) (app.types/ViewTab :tag :tree :label "|Call tree") (app.types/ViewTab :tag :sunburst :label |Sunburst)
                fn (tab)
                  let
                      tag $ :tag tab
                    keyed-element tag $ span $ {}
                      :class-name $ str-spaced style-tab $ if (= tag view) style-tab-active |
                      :inner-text $ :label tab
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn Op $ -> Unit
                          -> Unit
                        d! $ Op :view tag
          :schema $ quote $ Fn Tag (-> respo.schema/Component)
        'comp-watch $ %{} 'CodeEntry
          :doc "|Watching controls; only shown where the File System Access API exists."
          :code $ quote $ defcomp comp-watch (store)
            if
              not $ supports-watch?
              span $ {}
              match (:watching store)
                (:some file-name)
                  span $ {} (:class-name style-watching) (:title "|Click to stop watching")
                    :inner-text $ str "|● Watching " file-name
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      stop-watch! d!
                (:none)
                  span ({})
                    span $ {} (:class-name style-status-button) (:inner-text "|Watch file…")
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn Op $ -> Unit
                          -> Unit
                        watch! d!
                    match (:resumable store)
                      (:some file-name)
                        span $ {} (:class-name style-status-button)
                          :inner-text $ str "|Resume watching " file-name
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn Op $ -> Unit
                              -> Unit
                            resume-watch! d!
                      (:none)
                        span $ {}
          :schema $ quote $ Fn app.types/Store (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-welcome $ %{} 'CodeEntry
          :doc "|First screen: what the viewer reads, how to produce it, and the two ways to open a file."
          :code $ quote $ defcomp comp-welcome (remote-input)
            div
              {} $ :class-name style-welcome
              div
                {} $ :class-name style-welcome-card
                div
                  {} $ :class-name style-welcome-title
                  <> "|Calcit Viewer"
                div
                  {} $ :class-name style-welcome-lead
                  <> "|Read a Calcit program with its inferred types, one definition at a time."
                div
                  {} $ :class-name style-welcome-actions
                  span
                    {} $ :class-name style-primary
                    <> "|Open program-ir.cirru…"
                    input $ {} (:type |file) (:accept |.cirru) (:class-name style-file-input) (:on-change on-file-change)
                  if (supports-watch?)
                    span $ {} (:class-name style-secondary) (:inner-text "|Watch a file…")
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn Op $ -> Unit
                          -> Unit
                        watch! d!
                    span $ {}
                comp-remote-input remote-input false
                comp-md-block "|Generate the file in your project, then open `js-out/program-ir.cirru`:\n\n```bash\ncalcit calcit.cirru ir --sources-only\n```\n\nOr paste a GitHub repo (`owner/repo`, `owner/repo@ref`) or raw URL above to inspect its `calcit.cirru` Snapshot directly (source, docs, declared schemas, tests, project deps)." $ {} $ :class-name style-welcome-md
          :schema $ quote $ Fn String (-> respo.schema/Component) (:features :io :js-ffi :state)
        'style-app $ %{} 'CodeEntry
          :code $ quote $ defstyle style-app
            {} $ |& $ {} (:position :fixed) (:inset 0) (:display :flex) (:background-color "|var(--bg)") (:color "|var(--text)") (:font-family "|var(--font-ui)")
          :schema $ quote String
        'style-crumb $ %{} 'CodeEntry
          :code $ quote $ defstyle style-crumb
            {}
              |& $ {} (:color "|var(--text-2)") (:cursor :pointer) (:white-space :nowrap) (:padding "|0 2px") (:border-radius "|var(--radius-chip)")
              |&:hover $ {} (:color "|var(--text)") (:background-color "|var(--surface-2)")
          :schema $ quote String
        'style-crumb-active $ %{} 'CodeEntry
          :code $ quote $ defstyle style-crumb-active
            {} $ |& $ {} (:color "|var(--text)") (:font-weight 600)
          :schema $ quote String
        'style-crumbs $ %{} 'CodeEntry
          :code $ quote $ defstyle style-crumbs
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 2) (:flex 1) (:min-width 0) (:overflow :hidden) (:font-family "|var(--font-code)") (:font-size 12) (:padding "|0 6px")
          :schema $ quote String
        'style-empty $ %{} 'CodeEntry
          :code $ quote $ defstyle style-empty
            {} $ |& $ {} (:flex 1) (:display :flex) (:flex-direction :column) (:align-items :center) (:justify-content :center) (:gap 8) (:color "|var(--text-2)") (:animation "|viewer-fade var(--ease-enter)")
          :schema $ quote String
        'style-empty-hint $ %{} 'CodeEntry
          :code $ quote $ defstyle style-empty-hint
            {} $ |& $ {} (:font-size 13) (:margin-bottom 8)
          :schema $ quote String
        'style-empty-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-empty-title
            {} $ |& $ {} (:font-size 15) (:font-weight 600) (:color "|var(--text)")
          :schema $ quote String
        'style-error $ %{} 'CodeEntry
          :code $ quote $ defstyle style-error
            {} $ |& $ {} (:color "|var(--danger)") (:padding "|8px 16px") (:white-space :pre-wrap) (:font-size 13)
              :background-color "|color-mix(in srgb, var(--danger) 8%, transparent)"
          :schema $ quote String
        'style-file-input $ %{} 'CodeEntry
          :code $ quote $ defstyle style-file-input
            {} $ |& $ {} (:position :absolute) (:inset 0) (:opacity 0) (:cursor :pointer)
          :schema $ quote String
        'style-icon-button $ %{} 'CodeEntry
          :code $ quote $ defstyle style-icon-button
            {}
              |& $ {} (:width 24) (:height 24) (:display :inline-flex) (:align-items :center) (:justify-content :center) (:border-radius "|var(--radius)") (:color "|var(--text-2)") (:cursor :pointer) (:user-select :none) (:flex-shrink 0)
              |&:hover $ {} (:background-color "|var(--surface-2)") (:color "|var(--text)")
          :schema $ quote String
        'style-main $ %{} 'CodeEntry
          :code $ quote $ defstyle style-main
            {} $ |& $ {} (:flex 1) (:min-width 0) (:display :flex) (:flex-direction :column)
          :schema $ quote String
        'style-mode-badge-ir $ %{} 'CodeEntry
          :code $ quote $ defstyle style-mode-badge-ir
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--ok)") (:background-color "|var(--surface-2)") (:border "|1px solid var(--border)") (:flex-shrink 0)
          :schema $ quote String
        'style-mode-badge-snapshot $ %{} 'CodeEntry
          :code $ quote $ defstyle style-mode-badge-snapshot
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--dynamic)") (:background-color "|var(--surface)") (:border "|1px solid var(--border)") (:flex-shrink 0)
          :schema $ quote String
        'style-mode-banner $ %{} 'CodeEntry
          :code $ quote $ defstyle style-mode-banner
            {} $ |& $ {} (:display :flex) (:align-items :center) (:flex-wrap :wrap) (:gap 8) (:padding "|4px 12px") (:border-bottom "|1px solid var(--border)") (:background-color "|var(--surface-2)") (:font-size 12) (:color "|var(--text-2)") (:flex-shrink 0)
          :schema $ quote String
        'style-mode-code $ %{} 'CodeEntry
          :code $ quote $ defstyle style-mode-code
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:padding "|1px 4px") (:border-radius "|var(--radius-chip)") (:background-color "|var(--surface)") (:color "|var(--text)")
          :schema $ quote String
        'style-palette $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette
            {} $ |& $ {} (:width 560) (:max-width |90vw) (:background-color "|var(--surface)") (:border "|1px solid var(--border)") (:border-radius "|var(--radius-float)") (:box-shadow "|var(--shadow-float)") (:overflow :hidden) (:animation "|viewer-pop var(--ease-enter)")
          :schema $ quote String
        'style-palette-current $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-current
            {}
              |& $ {} $ :background-color "|var(--accent-soft)"
              |&:hover $ {} $ :background-color "|var(--accent-soft)"
          :schema $ quote String
        'style-palette-hint $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-hint
            {} $ |& $ {} (:padding "|6px 14px") (:font-size 11) (:color "|var(--text-3)") (:border-top "|1px solid var(--border)")
          :schema $ quote String
        'style-palette-input $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-input
            {} $ |& $ {} (:width |100%) (:height 40) (:padding "|0 14px") (:border :none) (:border-bottom "|1px solid var(--border)") (:outline :none) (:font-size 14) (:font-family :inherit) (:color "|var(--text)") (:background-color "|var(--surface)")
          :schema $ quote String
        'style-palette-item $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-item
            {}
              |& $ {} (:display :flex) (:align-items :baseline) (:gap 10) (:height 28) (:padding "|0 14px") (:cursor :pointer) (:font-family "|var(--font-code)") (:font-size 13) (:transition "|background-color var(--ease)")
              |&:hover $ {} $ :background-color "|var(--surface-2)"
          :schema $ quote String
        'style-palette-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-list
            {} $ |& $ {} (:max-height 360) (:overflow :auto) (:padding "|4px 0")
          :schema $ quote String
        'style-palette-mask $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-mask
            {} $ |& $ {} (:position :fixed) (:inset 0) (:z-index 50) (:background-color "|rgb(0 0 0 / 0.2)") (:display :flex) (:justify-content :center) (:align-items :flex-start) (:padding-top |12vh) (:animation "|viewer-fade var(--ease)")
          :schema $ quote String
        'style-palette-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-name
            {} $ |& $ {} (:color "|var(--text)")
          :schema $ quote String
        'style-palette-ns $ %{} 'CodeEntry
          :code $ quote $ defstyle style-palette-ns
            {} $ |& $ {} (:color "|var(--text-3)") (:font-size 12) (:overflow :hidden) (:text-overflow :ellipsis) (:white-space :nowrap)
          :schema $ quote String
        'style-panels $ %{} 'CodeEntry
          :code $ quote $ defstyle style-panels
            {} $ |& $ {} (:flex 1) (:min-height 0) (:display :flex) (:overflow-x :auto)
          :schema $ quote String
        'style-primary $ %{} 'CodeEntry
          :code $ quote $ defstyle style-primary
            {}
              |& $ {} (:position :relative) (:overflow :hidden) (:height 30) (:padding "|0 14px") (:display :inline-flex) (:align-items :center) (:border-radius "|var(--radius)") (:background-color "|var(--accent)") (:color |#ffffff) (:cursor :pointer) (:transition "|filter var(--ease)")
              |&:hover $ {} $ :filter "|brightness(1.08)"
          :schema $ quote String
        'style-remote-compact $ %{} 'CodeEntry
          :code $ quote $ defstyle style-remote-compact
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 4)
          :schema $ quote String
        'style-remote-compact-input $ %{} 'CodeEntry
          :code $ quote $ defstyle style-remote-compact-input
            {}
              |& $ {} (:width 190) (:height 18) (:padding "|0 6px") (:border "|1px solid var(--border)") (:border-radius "|var(--radius-chip)") (:background-color "|var(--bg)") (:color "|var(--text)") (:font-family "|var(--font-code)") (:font-size 11) (:outline :none)
              |&:focus $ {} $ :border-color "|var(--accent)"
          :schema $ quote String
        'style-remote-form $ %{} 'CodeEntry
          :code $ quote $ defstyle style-remote-form
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 8) (:margin-bottom 16)
          :schema $ quote String
        'style-remote-input $ %{} 'CodeEntry
          :code $ quote $ defstyle style-remote-input
            {}
              |& $ {} (:flex 1) (:min-width 0) (:height 32) (:padding "|0 10px") (:border "|1px solid var(--border)") (:border-radius "|var(--radius)") (:background-color "|var(--bg)") (:color "|var(--text)") (:font-family "|var(--font-code)") (:font-size 12) (:outline :none)
              |&:focus $ {} $ :border-color "|var(--accent)"
          :schema $ quote String
        'style-search $ %{} 'CodeEntry
          :code $ quote $ defstyle style-search
            {}
              |& $ {} (:height 24) (:padding "|0 10px") (:display :inline-flex) (:align-items :center) (:min-width 200) (:font-size 12) (:color "|var(--text-3)") (:border "|1px solid var(--border)") (:border-radius "|var(--radius)") (:background-color "|var(--bg)") (:cursor :pointer) (:flex-shrink 0)
              |&:hover $ {} (:border-color "|var(--accent)") (:color "|var(--text-2)")
          :schema $ quote String
        'style-secondary $ %{} 'CodeEntry
          :code $ quote $ defstyle style-secondary
            {}
              |& $ {} (:height 30) (:padding "|0 14px") (:display :inline-flex) (:align-items :center) (:border-radius "|var(--radius)") (:border "|1px solid var(--border)") (:color "|var(--text)") (:cursor :pointer) (:transition "|border-color var(--ease), color var(--ease)")
              |&:hover $ {} (:border-color "|var(--accent)") (:color "|var(--accent)")
          :schema $ quote String
        'style-skeleton-line $ %{} 'CodeEntry
          :code $ quote $ defstyle style-skeleton-line
            {} $ |& $ {} (:height 12) (:border-radius "|var(--radius)")
              :background "|linear-gradient(90deg, var(--skeleton) 25%, var(--skeleton-shine) 50%, var(--skeleton) 75%)"
              :background-size "|200% 100%"
              :animation "|viewer-shine 1.4s linear infinite"
          :schema $ quote String
        'style-skeleton-panel $ %{} 'CodeEntry
          :code $ quote $ defstyle style-skeleton-panel
            {} $ |& $ {} (:width 640) (:padding |16px) (:display :flex) (:flex-direction :column) (:gap 10) (:background-color "|var(--surface)") (:border-right "|1px solid var(--border)")
          :schema $ quote String
        'style-spinner $ %{} 'CodeEntry
          :code $ quote $ defstyle style-spinner
            {} $ |& $ {} (:display :inline-block) (:width 10) (:height 10) (:margin-right 6) (:vertical-align |-1px) (:border "|2px solid var(--border)") (:border-top-color "|var(--accent)") (:border-radius |50%) (:animation "|viewer-spin 0.8s linear infinite")
          :schema $ quote String
        'style-status-button $ %{} 'CodeEntry
          :code $ quote $ defstyle style-status-button
            {}
              |& $ {} (:position :relative) (:overflow :hidden) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:cursor :pointer) (:color "|var(--accent)")
              |&:hover $ {} $ :background-color "|var(--accent-soft)"
          :schema $ quote String
        'style-status-hint $ %{} 'CodeEntry
          :code $ quote $ defstyle style-status-hint
            {} $ |& $ {} (:margin-left :auto) (:color "|var(--text-3)") (:white-space :nowrap)
          :schema $ quote String
        'style-status-text $ %{} 'CodeEntry
          :code $ quote $ defstyle style-status-text
            {} $ |& $ {} (:white-space :nowrap) (:overflow :hidden) (:text-overflow :ellipsis) (:min-width 0)
          :schema $ quote String
        'style-statusbar $ %{} 'CodeEntry
          :code $ quote $ defstyle style-statusbar
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 12) (:height 24) (:padding "|0 8px") (:border-top "|1px solid var(--border)") (:background-color "|var(--surface)") (:font-size 11) (:color "|var(--text-2)") (:flex-shrink 0)
          :schema $ quote String
        'style-tab $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tab
            {}
              |& $ {} (:padding "|0 8px") (:height 24) (:display :inline-flex) (:align-items :center) (:font-size 12) (:cursor :pointer) (:color "|var(--text-2)") (:border-radius "|var(--radius)") (:user-select :none) (:flex-shrink 0)
              |&:hover $ {} (:background-color "|var(--surface-2)") (:color "|var(--text)")
          :schema $ quote String
        'style-tab-active $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tab-active
            {}
              |& $ {} (:color "|var(--accent)") (:background-color "|var(--accent-soft)")
              |&:hover $ {} (:color "|var(--accent)") (:background-color "|var(--accent-soft)")
          :schema $ quote String
        'style-tabs $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tabs
            {} $ |& $ {} (:display :flex) (:gap 2) (:padding "|0 8px") (:border-left "|1px solid var(--border)") (:border-right "|1px solid var(--border)") (:flex-shrink 0)
          :schema $ quote String
        'style-toolbar $ %{} 'CodeEntry
          :code $ quote $ defstyle style-toolbar
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 4) (:height 36) (:padding "|0 8px") (:border-bottom "|1px solid var(--border)") (:background-color "|var(--surface)") (:flex-shrink 0)
          :schema $ quote String
        'style-updated $ %{} 'CodeEntry
          :code $ quote $ defstyle style-updated
            {} $ |& $ {} (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--ok)") (:background-color "|color-mix(in srgb, var(--ok) 14%, transparent)") (:cursor :pointer)
          :schema $ quote String
        'style-watching $ %{} 'CodeEntry
          :code $ quote $ defstyle style-watching
            {} $ |& $ {} (:color "|var(--ok)") (:cursor :pointer)
          :schema $ quote String
        'style-welcome $ %{} 'CodeEntry
          :code $ quote $ defstyle style-welcome
            {} $ |& $ {} (:flex 1) (:display :flex) (:align-items :center) (:justify-content :center) (:padding 24) (:animation "|viewer-fade var(--ease-enter)")
          :schema $ quote String
        'style-welcome-actions $ %{} 'CodeEntry
          :code $ quote $ defstyle style-welcome-actions
            {} $ |& $ {} (:display :flex) (:gap 8) (:margin-bottom 16)
          :schema $ quote String
        'style-welcome-card $ %{} 'CodeEntry
          :code $ quote $ defstyle style-welcome-card
            {} $ |& $ {} (:max-width 560) (:padding "|32px 36px") (:background-color "|var(--surface)") (:border "|1px solid var(--border)") (:border-radius "|var(--radius-float)")
          :schema $ quote String
        'style-welcome-lead $ %{} 'CodeEntry
          :code $ quote $ defstyle style-welcome-lead
            {} $ |& $ {} (:color "|var(--text-2)") (:margin-bottom 20)
          :schema $ quote String
        'style-welcome-md $ %{} 'CodeEntry
          :code $ quote $ defstyle style-welcome-md
            {} $ |& $ {} (:color "|var(--text-2)") (:font-size 13)
          :schema $ quote String
        'style-welcome-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-welcome-title
            {} $ |& $ {} (:font-size 20) (:font-weight 600) (:color "|var(--text)") (:margin-bottom 4)
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc "|Root component.")
        :code $ quote $ ns app.comp.container
          :require
            respo.core :refer $ defcomp div span <> keyed-> keyed-element keyed-component input event-value keyboard-info
            respo.css :refer $ defstyle
            respo-ui.css :as css
            respo-md.comp.md :refer $ comp-md-block
            app.types :refer $ Op
            app.loader :refer $ on-file-change watch! resume-watch! stop-watch! supports-watch? load-remote!
            app.program :refer $ search-defs split-id
            app.comp.nav :refer $ comp-nav
            app.comp.panel :refer $ comp-panel
            app.comp.graph :refer $ comp-call-tree comp-sunburst
            app.comp.prompt :refer $ comp-prompt
            app.prompt :refer $ compose-prompt
    'app.comp.graph $ %{} 'FileEntry
      :defs $ {}
        'CallWalk $ %{} 'CodeEntry
          :code $ quote $ defstruct CallWalk
            :seen $ Set String
            :owner $ Map String String
            :frontier $ List String
          :schema $ quote StructDef
        'at-least $ %{} 'CodeEntry
          :code $ quote $ defn at-least (lo x)
            if (< x lo) lo x
          :schema $ quote $ Fn Number Number (-> Number)
        'call-children $ %{} 'CodeEntry
          :doc "|Dependencies of a definition shown in the call tree; libraries only when they are visible."
          :code $ quote $ defn call-children (program show-libs? id)
            match (lookup-def program id)
              (:none) ([])
              (:some info)
                .filter (:deps info)
                  fn (dep)
                    or show-libs? $ -> (:namespaces program)
                      .get $ .unwrap-or
                        .get (split-id dep) 0
                        , |
                      .map $ fn (ns-info)
                        = :project $ :origin ns-info
                      .unwrap-or false
          :schema $ quote $ Fn app.types/Program Bool String
            -> $ List String
        'call-json $ %{} 'CodeEntry
          :doc "|Call tree from `root` as JSON for the sunburst, breadth first: each definition appears once, under the first caller that reaches it, down to 6 levels."
          :code $ quote $ defn call-json (program show-libs? root)
            let
                state $ foldl (range 6)
                  CallWalk :seen (#{} root) :owner ({}) :frontier $ [] root
                  fn (state _depth)
                    foldl (:frontier state)
                      assoc state :frontier $ []
                      fn (acc parent)
                        foldl (call-children program show-libs? parent) acc $ fn (walk child)
                          let
                              seen $ :seen walk
                            if (.includes? seen child) walk $ struct-with walk
                              :seen $ .include seen child
                              :owner $ .assoc (:owner walk) child parent
                              :frontier $ .concat (:frontier walk) ([] child)
              node-json program root $ :owner state
          :schema $ quote $ Fn app.types/Program Bool String (-> String)
        'comp-call-node $ %{} 'CodeEntry
          :doc "|One call tree row and, when expanded, its callees. A definition already on the path is marked instead of expanded again."
          :code $ quote $ defn comp-call-node (program show-libs? expanded path id)
            let
                key $ .join-string
                  .concat path $ [] id
                  , "| > "
                looped? $ .includes? path id
                children $ if looped? ([]) (call-children program show-libs? id)
                open? $ .includes? expanded key
              div ({})
                div
                  {} $ :class-name style-tree-row
                  span $ {} (:class-name style-tree-toggle)
                    :inner-text $ cond
                        .empty? children
                        , "|·"
                      open? "|▾"
                      true "|▸"
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      if
                        not $ .empty? children
                        d! $ Op :toggle-node key
                        , &unit
                  span
                    {} (:class-name style-tree-name) (:title "|Click to expand, ↗ to read the code")
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn Op $ -> Unit
                          -> Unit
                        if
                          not $ .empty? children
                          d! $ Op :toggle-node key
                          , &unit
                    span $ {} (:class-name style-tree-ns)
                      :inner-text $ str
                        .unwrap-or
                          .get (split-id id) 0
                          , |
                        , |/
                    span $ {} (:class-name style-tree-def)
                      :inner-text $ .unwrap-or
                        .get (split-id id) 1
                        , id
                  span $ {} (:class-name style-tree-open) (:inner-text "|↗") (:title "|Read the code")
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :focus id
                  if looped?
                    span $ {} (:class-name style-tree-note) (:inner-text "|↻ already on this path")
                    span $ {} (:class-name style-tree-note)
                      :inner-text $ if (.empty? children) | $ str (.len children)
                        if
                          = 1 $ .len children
                          , "| callee" "| callees"
                if
                  and open? $ not looped?
                  keyed->
                    {} $ :class-name style-tree-children
                    .map children $ fn (child)
                      keyed-element child $ comp-call-node program show-libs? expanded
                        .concat path $ [] id
                        , child
                  span $ {}
          :schema $ quote $ Fn app.types/Program Bool (Set String) (List String) String (-> respo.schema/Element)
        'comp-call-tree $ %{} 'CodeEntry
          :doc "|Collapsible call tree from a chosen root: an entry or the first open panel. Rows expand in place; ↗ opens the code."
          :code $ quote $ defcomp comp-call-tree (program prefs expanded tree-root)
            let
                root $ structure-root program prefs tree-root
                show-libs? $ :show-libs? prefs
              div
                {} $ :class-name style-graph
                comp-root-picker program prefs root $ div
                  {} $ :class-name style-graph-actions
                  span $ {} (:class-name style-graph-button) (:inner-text "|Expand 3 levels")
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :set-expanded $ expand-keys program show-libs? ([]) root 3
                  span $ {} (:class-name style-graph-button) (:inner-text |Collapse)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :set-expanded $ #{}
                if
                  .some? $ lookup-def program root
                  div
                    {} $ :class-name style-tree
                    comp-call-node program show-libs? (.include expanded root) ([]) root
                  div $ {} (:class-name style-graph-hint) (:inner-text "|Pick a root above.")
          :schema $ quote $ Fn app.types/Program app.types/Prefs (Set String) (Option String) (-> respo.schema/Component)
        'comp-root-picker $ %{} 'CodeEntry
          :doc "|Choose the structure root among the program entries and the first open panel; extra controls go on the right."
          :code $ quote $ defn comp-root-picker (program prefs root extra)
            let
                panel $ .first $ :stack prefs
                entry-roots $ .flat-map (:entries program)
                  fn (entry)
                    if
                      .empty? $ :init-fn entry
                      []
                      [] $ [] (:name entry) (:init-fn entry)
                choices $ match panel
                  (:some id)
                    if
                      .any? entry-roots $ fn (pair)
                        = (.get pair 1) (Some id)
                      , entry-roots $ .concat entry-roots $ [] ([] |panel id)
                  (:none) entry-roots
              div
                {} $ :class-name style-graph-bar
                span $ {} (:class-name style-graph-label) (:inner-text |Root)
                keyed->
                  {} $ :class-name style-graph-roots
                  .map choices $ fn (pair)
                    let
                        label $ .unwrap-or (.get pair 0) |
                        id $ .unwrap-or (.get pair 1) |
                      keyed-element (str label |: id)
                        span
                          {} (:title id)
                            :class-name $ str-spaced style-graph-root $ if (= id root) style-graph-root-active |
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn Op $ -> Unit
                                -> Unit
                              d! $ Op :tree-root id
                          span $ {} (:class-name style-graph-root-label) (:inner-text label)
                          span $ {} $ :inner-text
                            .unwrap-or
                              .get (split-id id) 1
                              , id
                , extra
          :schema $ quote $ Fn app.types/Program app.types/Prefs String respo.schema/Element (-> respo.schema/Element)
        'comp-sunburst $ %{} 'CodeEntry
          :doc "|Canvas sunburst centred in the view: calls from the root, rings by depth and sized by source, or namespaces and their definitions. Clicking zooms; the corner card links to the code."
          :code $ quote $ defcomp comp-sunburst (program prefs tree-root mode)
            let
                root $ structure-root program prefs tree-root
                show-libs? $ :show-libs? prefs
                json $ if (= mode :namespaces) (namespace-json program show-libs?) (call-json program show-libs? root)
              div
                {} $ :class-name style-graph-column
                comp-root-picker program prefs root $ keyed->
                  {} $ :class-name style-graph-actions
                  .map
                    [] (app.types/ViewTab :tag :calls :label |Calls) (app.types/ViewTab :tag :namespaces :label |Namespaces)
                    fn (tab)
                      let
                          tag $ :tag tab
                        keyed-element tag $ span $ {}
                          :class-name $ str-spaced style-graph-button $ if (= tag mode) style-graph-button-active |
                          :inner-text $ :label tab
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn Op $ -> Unit
                              -> Unit
                            d! $ Op :sun-mode tag
                div $ {} (:class-name style-graph-hint)
                  :inner-text "|Click a ring to zoom in, the centre to go up. The card in the corner opens the code."
                div $ {} (:class-name style-sun-host) (:data-sunburst json)
                  :data-depth $ if (= mode :namespaces) |2 |6
          :schema $ quote $ Fn app.types/Program app.types/Prefs (Option String) Tag (-> respo.schema/Component)
        'expand-keys $ %{} 'CodeEntry
          :doc "|Call tree row keys to expand `depth` levels below `id`, stopping at definitions already on the path."
          :code $ quote $ defn expand-keys (program show-libs? path id depth)
            let
                key $ .join-string
                  .concat path $ [] id
                  , "| > "
              if
                or (<= depth 0) (.includes? path id)
                #{}
                .union (#{} key)
                  foldl (call-children program show-libs? id) (#{})
                    fn (acc child)
                      .union acc $ expand-keys program show-libs?
                        .concat path $ [] id
                        , child $ dec depth
          :schema $ quote $ Fn app.types/Program Bool (List String) String Number
            -> $ Set String
        'json-node $ %{} 'CodeEntry
          :doc "|JSON object for a definition with its already encoded children."
          :code $ quote $ defn json-node (program id children)
            let
                info $ lookup-def program id
                name $ .unwrap-or
                  .get (split-id id) 1
                  , id
              str "|{\"n\":" (json-string name) "|,\"i\":" (json-string id) "|,\"s\":"
                match info
                  (:some d) (:size d)
                  (:none) 1
                , "|,\"t\":"
                  json-string $ match info
                    (:some d)
                      .unwrap-or (:type d) |
                    (:none) |
                  , "|,\"k\":"
                    json-string $ match info
                      (:some d) (:head d)
                      (:none) |
                    , "|,\"c\":[" (.join-string children |,) |]}
          :schema $ quote $ Fn app.types/Program String (List String) (-> String)
        'json-string $ %{} 'CodeEntry (:doc "|JSON string literal.")
          :code $ quote $ defn json-string (text)
            str "|\""
              -> text (.replace |\ |\\) (.replace "|\"" "|\\\"") (.replace &newline |\n)
              , "|\""
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |escapes)
            :code $ quote $ assert= "|\"a\\\"b\"" (json-string "|a\"b")
        'namespace-json $ %{} 'CodeEntry
          :doc "|Package → namespaces → definitions as JSON for the sunburst."
          :code $ quote $ defn namespace-json (program show-libs?)
            let
                visible $ .filter
                  sorted-values $ :namespaces program
                  fn (ns-info)
                    or show-libs? $ = :project $ :origin ns-info
              str "|{\"n\":"
                json-string $ :package program
                , "|,\"i\":"
                  json-string $ :package program
                  , "|,\"s\":1,\"t\":\"\",\"k\":\"package\",\"c\":["
                    .join-string
                      .map visible $ fn (ns-info)
                        str "|{\"n\":"
                          json-string $ :name ns-info
                          , "|,\"i\":"
                            json-string $ :name ns-info
                            , "|,\"s\":1,\"t\":\"\",\"k\":\"namespace\",\"c\":["
                              .join-string
                                .map
                                  sorted-values $ :defs ns-info
                                  fn (info)
                                    json-node program (:id info) ([])
                                , |,
                              , |]}
                      , |,
                    , |]}
          :schema $ quote $ Fn app.types/Program Bool (-> String)
        'node-json $ %{} 'CodeEntry
          :doc "|One sunburst node and the children whose owner is it."
          :code $ quote $ defn node-json (program id owner)
            let
                children $ -> owner
                  .filter-kv $ fn (child parent) (= parent id)
                  .keys
                  .to-list
                  .sort $ fn (a b) (.compare a b)
              json-node program id $ .map children $ fn (child) (node-json program child owner)
          :schema $ quote $ Fn app.types/Program String (Map String String) (-> String)
        'structure-root $ %{} 'CodeEntry
          :doc "|Root of the structure views: the chosen one, else the first open panel, else the default entry."
          :code $ quote $ defn structure-root (program prefs tree-root)
            match tree-root
              (:some id) id
              (:none)
                .unwrap-or
                  .first $ :stack prefs
                  :init-fn program
          :schema $ quote $ Fn app.types/Program app.types/Prefs (Option String) (-> String)
        'style-graph $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph
            {} $ |& $ {} (:flex 1) (:overflow :auto) (:padding "|12px 20px 40px") (:background-color "|var(--surface)")
          :schema $ quote String
        'style-graph-actions $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-actions
            {} $ |& $ {} (:display :flex) (:gap 4)
          :schema $ quote String
        'style-graph-bar $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-bar
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 8) (:flex-wrap :wrap) (:padding-bottom 8) (:border-bottom "|1px solid var(--border)")
          :schema $ quote String
        'style-graph-button $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-button
            {}
              |& $ {} (:height 26) (:padding "|0 10px") (:display :inline-flex) (:align-items :center) (:border-radius "|var(--radius)") (:font-size 12) (:color "|var(--text-2)") (:cursor :pointer) (:user-select :none)
              |&:hover $ {} (:background-color "|var(--surface-2)") (:color "|var(--text)")
          :schema $ quote String
        'style-graph-button-active $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-button-active
            {} $ |& $ {} (:color "|var(--accent)") (:background-color "|var(--accent-soft)")
          :schema $ quote String
        'style-graph-column $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-column
            {} $ |& $ {} (:flex 1) (:min-height 0) (:display :flex) (:flex-direction :column) (:padding "|12px 20px") (:background-color "|var(--surface)")
          :schema $ quote String
        'style-graph-hint $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-hint
            {} $ |& $ {} (:font-size 12) (:color "|var(--text-3)") (:margin "|6px 0")
          :schema $ quote String
        'style-graph-label $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-label
            {} $ |& $ {} (:font-size 11) (:font-weight 600) (:text-transform :uppercase) (:letter-spacing |0.06em) (:color "|var(--text-3)")
          :schema $ quote String
        'style-graph-root $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-root
            {}
              |& $ {} (:display :inline-flex) (:align-items :center) (:gap 6) (:height 26) (:padding "|0 10px") (:border "|1px solid var(--border)") (:border-radius "|var(--radius)") (:font-family "|var(--font-code)") (:font-size 12) (:color "|var(--text)") (:cursor :pointer)
                :transition "|border-color var(--ease), background-color var(--ease)"
              |&:hover $ {} $ :border-color "|var(--accent)"
          :schema $ quote String
        'style-graph-root-active $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-root-active
            {} $ |& $ {} (:border-color "|var(--accent)") (:background-color "|var(--accent-soft)") (:color "|var(--accent)")
          :schema $ quote String
        'style-graph-root-label $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-root-label
            {} $ |& $ {} (:font-family "|var(--font-ui)") (:font-size 10) (:color "|var(--text-3)")
          :schema $ quote String
        'style-graph-roots $ %{} 'CodeEntry
          :code $ quote $ defstyle style-graph-roots
            {} $ |& $ {} (:display :flex) (:gap 4) (:flex-wrap :wrap) (:flex 1)
          :schema $ quote String
        'style-sun-host $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sun-host
            {} $ |& $ {} (:position :relative) (:flex 1) (:min-height 360) (:display :flex) (:align-items :center) (:justify-content :center) (:overflow :hidden) (:animation "|viewer-fade var(--ease-enter)")
          :schema $ quote String
        'style-tree $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree
            {} $ |& $ {} (:padding-top 8) (:animation "|viewer-fade var(--ease-enter)")
          :schema $ quote String
        'style-tree-children $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-children
            {} $ |& $ {} (:margin-left 7) (:padding-left 12) (:border-left "|1px solid var(--code-guide)") (:animation "|viewer-fade var(--ease-enter)")
          :schema $ quote String
        'style-tree-def $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-def
            {} $ |& $ {} (:color "|var(--text)")
          :schema $ quote String
        'style-tree-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-name
            {}
              |& $ {} (:display :inline-flex) (:align-items :baseline) (:gap 2) (:cursor :pointer) (:padding "|0 4px") (:border-radius "|var(--radius-chip)")
              |&:hover $ {} $ :background-color "|var(--surface-2)"
          :schema $ quote String
        'style-tree-note $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-note
            {} $ |& $ {} (:margin-left 8) (:font-size 11) (:color "|var(--text-3)")
          :schema $ quote String
        'style-tree-ns $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-ns
            {} $ |& $ {} (:font-size 11) (:color "|var(--text-3)")
          :schema $ quote String
        'style-tree-open $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-open
            {} $ |& $ {} (:margin-left 4) (:padding "|0 4px") (:color "|var(--accent)") (:cursor :pointer) (:opacity 0) (:transition "|opacity var(--ease)")
          :schema $ quote String
        'style-tree-row $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-row
            {}
              |& $ {} (:display :flex) (:align-items :center) (:font-family "|var(--font-code)") (:font-size 13) (:line-height |24px) (:white-space :nowrap)
              "|&:hover [class*=style-tree-open]" $ {} $ :opacity 1
          :schema $ quote String
        'style-tree-toggle $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tree-toggle
            {} $ |& $ {} (:display :inline-block) (:width 16) (:cursor :pointer) (:color "|var(--text-3)") (:user-select :none)
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc "|Call tree and sunburst structure views.")
        :code $ quote $ ns app.comp.graph
          :require
            respo.core :refer $ defcomp div span <> keyed-> keyed-element
            respo.css :refer $ defstyle
            app.types :refer $ Op NsInfo DefInfo EntryInfo
            app.program :refer $ lookup-def split-id sorted-values
    'app.comp.nav $ %{} 'FileEntry
      :defs $ {}
        'comp-nav $ %{} 'CodeEntry
          :doc "|Sidebar: the call tree from each program entry by default; typing a filter switches to matching definitions grouped by namespace."
          :code $ quote $ defcomp comp-nav (program prefs changed toggled side-toggled)
            let
                query $ .trim $ :filter prefs
                open-ids $ .to-set $ :stack prefs
                visible $ ->
                  sorted-values $ :namespaces program
                  .filter $ fn (ns-info)
                    or (:show-libs? prefs)
                      = :project $ :origin ns-info
              div
                {} $ :class-name style-nav
                div
                  {} $ :class-name style-nav-tools
                  input $ {} (:class-name style-filter) (:placeholder "|Search definitions")
                    :value $ :filter prefs
                    :on-input $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :filter $ event-value e
                  div
                    {} (:class-name style-check)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn Op $ -> Unit
                          -> Unit
                        d! $ Op :toggle-libs
                    <> $ if (:show-libs? prefs) "|☑ Show libraries" "|☐ Show libraries"
                if
                  and (.empty? query)
                    not $ .empty? $ :entries program
                  comp-side-tree program (:show-libs? prefs) open-ids changed side-toggled
                  comp-nav-results program visible query open-ids changed toggled
          :schema $ quote $ Fn app.types/Program app.types/Prefs (Set String) (Set String) (Set String) (-> respo.schema/Component)
        'comp-nav-def $ %{} 'CodeEntry
          :doc "|One definition row; the dot shows how much of its source types still mention Dynamic."
          :code $ quote $ defcomp comp-nav-def (info open? changed?)
            let
                ratio $ dynamic-ratio info
                color $ cond
                    < ratio 0
                    , "|hsl(0, 0%, 85%)"
                  (= ratio 0) "|hsl(140, 50%, 55%)"
                  (< ratio 0.2) "|hsl(50, 85%, 55%)"
                  true "|hsl(25, 85%, 55%)"
              div
                {}
                  :class-name $ str-spaced style-nav-def (if open? style-nav-open |) (if changed? style-nav-changed |)
                  :title $ if (< ratio 0) (:id info)
                    str (:id info) &newline "|Dynamic in "
                      .round $ * 100 ratio
                      , "|% of recorded types"
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :open 0 $ :id info
                span $ {} (:class-name style-dot)
                  :style $ {} $ :background-color color
                span $ {} (:class-name style-def-name)
                  :inner-text $ :name info
                span $ {} (:class-name style-kind)
                  :inner-text $ head-label $ :head info
          :schema $ quote $ Fn DefInfo Bool Bool (-> respo.schema/Component)
        'comp-nav-ns $ %{} 'CodeEntry
          :doc "|A namespace header that folds its definitions; namespaces start folded, and those with open or matching definitions open."
          :code $ quote $ defn comp-nav-ns (ns-info defs open? open-ids changed)
            div ({})
              div
                {} (:class-name style-ns-name)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :toggle-ns $ :name ns-info
                span $ {} (:inner-text "|▸")
                  :class-name $ str-spaced style-fold $ if open? style-fold-open |
                <> $ :name ns-info
                if
                  = :project $ :origin ns-info
                  span $ {}
                  span $ {} (:class-name style-origin)
                    :inner-text $ .to-string $ :origin ns-info
                span $ {} (:class-name style-count)
                  :inner-text $ str $ .len defs
              if open?
                keyed->
                  {} $ :class-name style-ns-defs
                  .map defs $ fn (info)
                    keyed-component (:name info)
                      comp-nav-def info
                        .includes? open-ids $ :id info
                        .includes? changed $ :id info
                span $ {}
          :schema $ quote $ Fn NsInfo (List DefInfo) Bool (Set String) (Set String) (-> respo.schema/Element)
        'comp-nav-results $ %{} 'CodeEntry
          :doc "|Search mode: definitions whose id contains the query, grouped by namespace."
          :code $ quote $ defn comp-nav-results (program visible query open-ids changed toggled)
            div
              {} $ :class-name style-nav-list
              if (no-match? visible query)
                div $ {} (:class-name style-nav-empty)
                  :inner-text $ str "|No definitions match “" query "|”"
                span $ {}
              keyed-> ({})
                .map visible $ fn (ns-info)
                  let
                      defs $ ->
                        sorted-values $ :defs ns-info
                        .filter $ fn (info)
                          or (.empty? query)
                            .includes? (:id info) query
                    keyed-element (:name ns-info)
                      if (.empty? defs)
                        span $ {}
                        let
                            default-open? $ or
                              not $ .empty? query
                              .any? defs $ fn (info)
                                .includes? open-ids $ :id info
                            open? $ not= default-open? $ .includes? toggled (:name ns-info)
                          comp-nav-ns ns-info defs open? open-ids changed
          :schema $ quote $ Fn app.types/Program (List NsInfo) String (Set String) (Set String) (Set String) (-> respo.schema/Element)
        'comp-side-tree $ %{} 'CodeEntry
          :doc "|Call tree from every program entry: init and reload roots start open, other rows open on the arrow; clicking a name opens it as the first panel."
          :code $ quote $ defn comp-side-tree (program show-libs? open-ids changed toggled)
            keyed->
              {} $ :class-name style-nav-list
              .map (:entries program)
                fn (entry)
                  let
                      roots $ if
                        = (:reload-fn entry) (:init-fn entry)
                        [] $ :init-fn entry
                        [] (:init-fn entry) (:reload-fn entry)
                    keyed-element (:name entry)
                      div
                        {} $ :class-name style-side-entry
                        div
                          {} (:class-name style-entries-title)
                            :title $ if
                              .empty? $ :description entry
                              :name entry
                              :description entry
                          <> $ :name entry
                        keyed-> ({})
                          .map
                            .filter roots $ fn (id)
                              not $ .empty? id
                            fn (id)
                              keyed-element id $ side-node program show-libs? open-ids changed toggled (:name entry) ([]) id
          :schema $ quote $ Fn app.types/Program Bool (Set String) (Set String) (Set String) (-> respo.schema/Element)
        'head-label $ %{} 'CodeEntry
          :doc "|Short kind label from a definition's leading leaf."
          :code $ quote $ defn head-label (head)
            cond
                = head |defn
                , |fn
              (= head |defcomp) |comp
              (= head |defstyle) |css
              (= head |defmacro) |macro
              (includes? (#{} |defstruct |defenum |deftrait |defimpl |defrecord) head)
                , |type
              (includes? (#{} |def |defref) head)
                , |val
              true head
          :schema $ quote $ Fn String (-> String)
        'no-match? $ %{} 'CodeEntry
          :doc "|Whether a non-empty filter matches no definition in the visible namespaces."
          :code $ quote $ defn no-match? (visible query)
            and
              not $ .empty? query
              not $ .any? visible $ fn (ns-info)
                .any?
                  sorted-values $ :defs ns-info
                  fn (info)
                    .includes? (:id info) query
          :schema $ quote $ Fn (List NsInfo) String (-> Bool)
        'side-node $ %{} 'CodeEntry
          :doc "|One sidebar tree row and its callees when open. A definition already on the path is marked instead of repeated."
          :code $ quote $ defn side-node (program show-libs? open-ids changed toggled prefix path id)
            let
                key $ str prefix |: $ .join-string
                  .concat path $ [] id
                  , "| > "
                looped? $ .includes? path id
                children $ if looped? ([]) (call-children program show-libs? id)
                open? $ and (not looped?)
                  not= (.empty? path) (.includes? toggled key)
                info $ lookup-def program id
                depth $ .len path
              div ({})
                div
                  {}
                    :class-name $ str-spaced style-side-row
                      if (.includes? open-ids id) style-side-open |
                      if (.includes? changed id) style-side-changed |
                    :style $ {} $ :padding-left
                      + 6 $ * 12 depth
                    :title id
                  span $ {}
                    :inner-text $ cond (looped? "|↻")
                      (.empty? children) "|·"
                      true "|▸"
                    :class-name $ str-spaced style-side-toggle $ if open? style-fold-open |
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      if (.empty? children) &unit $ d! $ Op :toggle-side key
                  span $ {} (:class-name style-def-name)
                    :inner-text $ .unwrap-or
                      .get (split-id id) 1
                      , id
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :open 0 id
                  span $ {} (:class-name style-kind)
                    :inner-text $ match info
                      (:some d)
                        head-label $ :head d
                      (:none) |
                if open?
                  keyed->
                    {} $ :class-name style-ns-defs
                    .map children $ fn (child)
                      keyed-element child $ side-node program show-libs? open-ids changed toggled prefix
                        .concat path $ [] id
                        , child
                  span $ {}
          :schema $ quote $ Fn app.types/Program Bool (Set String) (Set String) (Set String) String (List String) String (-> respo.schema/Element)
        'style-check $ %{} 'CodeEntry
          :code $ quote $ defstyle style-check
            {}
              |& $ {} (:font-size 12) (:color "|var(--sidebar-text-2)") (:display :flex) (:align-items :center) (:gap 4) (:cursor :pointer) (:user-select :none)
              |&:hover $ {} $ :color "|var(--sidebar-text)"
          :schema $ quote String
        'style-count $ %{} 'CodeEntry
          :code $ quote $ defstyle style-count
            {} $ |& $ {} (:margin-left :auto) (:font-size 11) (:color "|var(--sidebar-text-2)")
          :schema $ quote String
        'style-def-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-def-name
            {} $ |& $ {} (:overflow :hidden) (:text-overflow :ellipsis) (:min-width 0)
          :schema $ quote String
        'style-dot $ %{} 'CodeEntry
          :code $ quote $ defstyle style-dot
            {} $ |& $ {} (:display :inline-block) (:width 6) (:height 6) (:border-radius |50%) (:margin-right 8) (:flex-shrink 0)
          :schema $ quote String
        'style-entries-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-entries-title
            {} $ |& $ {} (:padding "|4px 10px") (:font-size 11) (:font-weight 600) (:letter-spacing |0.06em) (:text-transform :uppercase) (:color "|var(--sidebar-text-2)")
          :schema $ quote String
        'style-filter $ %{} 'CodeEntry
          :code $ quote $ defstyle style-filter
            {}
              |& $ {} (:width |100%) (:padding "|4px 8px") (:border "|1px solid transparent") (:border-radius "|var(--radius)") (:outline :none) (:font-size 12) (:color "|var(--sidebar-text)") (:background-color "|var(--sidebar-hover)") (:font-family :inherit)
              |&:focus $ {} $ :border-color "|var(--accent)"
              |&::placeholder $ {} $ :color "|var(--sidebar-text-2)"
          :schema $ quote String
        'style-fold $ %{} 'CodeEntry
          :code $ quote $ defstyle style-fold
            {} $ |& $ {} (:width 10) (:color "|var(--sidebar-text-2)") (:flex-shrink 0) (:display :inline-block) (:transition "|transform var(--ease)")
          :schema $ quote String
        'style-fold-open $ %{} 'CodeEntry
          :code $ quote $ defstyle style-fold-open
            {} $ |& $ {} (:transform "|rotate(90deg)")
          :schema $ quote String
        'style-kind $ %{} 'CodeEntry
          :code $ quote $ defstyle style-kind
            {} $ |& $ {} (:margin-left :auto) (:padding-left 6) (:font-size 11) (:color "|var(--sidebar-text-2)") (:flex-shrink 0)
          :schema $ quote String
        'style-nav $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav
            {} $ |& $ {} (:width 240) (:flex-shrink 0) (:display :flex) (:flex-direction :column) (:background-color "|var(--sidebar)") (:color "|var(--sidebar-text)")
          :schema $ quote String
        'style-nav-changed $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav-changed
            {} $ |& $ {} (:color "|var(--ok)") (:font-weight 600)
          :schema $ quote String
        'style-nav-def $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav-def
            {}
              |& $ {} (:display :flex) (:align-items :center) (:height 22) (:padding "|0 8px 0 22px") (:cursor :pointer) (:font-family "|var(--font-code)") (:font-size 12) (:white-space :nowrap) (:border-left "|2px solid transparent") (:transition "|background-color var(--ease), color var(--ease)")
              |&:hover $ {} $ :background-color "|var(--sidebar-hover)"
          :schema $ quote String
        'style-nav-empty $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav-empty
            {} $ |& $ {} (:padding "|12px 16px") (:font-size 12) (:color "|var(--sidebar-text-2)")
          :schema $ quote String
        'style-nav-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav-list
            {}
              |& $ {} (:flex 1) (:overflow :auto) (:padding-bottom 40) (:scrollbar-color "|var(--sidebar-scrollbar-thumb) transparent")
              |&::-webkit-scrollbar-thumb $ {} $ :background-color "|var(--sidebar-scrollbar-thumb)"
          :schema $ quote String
        'style-nav-open $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav-open
            {} $ |& $ {} (:color |#ffffff) (:background-color "|var(--sidebar-active)") (:border-left-color "|var(--accent)")
          :schema $ quote String
        'style-nav-tools $ %{} 'CodeEntry
          :code $ quote $ defstyle style-nav-tools
            {} $ |& $ {} (:padding 8) (:display :flex) (:flex-direction :column) (:gap 6)
          :schema $ quote String
        'style-ns-defs $ %{} 'CodeEntry
          :code $ quote $ defstyle style-ns-defs
            {} $ |& $ {} (:animation "|viewer-fade var(--ease-enter)")
          :schema $ quote String
        'style-ns-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-ns-name
            {}
              |& $ {} (:display :flex) (:align-items :center) (:gap 6) (:height 26) (:padding "|0 8px") (:font-size 12) (:color "|var(--sidebar-text-2)") (:cursor :pointer) (:user-select :none)
              |&:hover $ {} $ :color "|var(--sidebar-text)"
          :schema $ quote String
        'style-origin $ %{} 'CodeEntry
          :code $ quote $ defstyle style-origin
            {} $ |& $ {} (:font-size 10) (:padding "|0 4px") (:border-radius "|var(--radius-chip)") (:background-color "|var(--sidebar-hover)")
          :schema $ quote String
        'style-side-changed $ %{} 'CodeEntry
          :code $ quote $ defstyle style-side-changed
            {} $ |& $ {} (:color "|var(--ok)") (:font-weight 600)
          :schema $ quote String
        'style-side-entry $ %{} 'CodeEntry
          :code $ quote $ defstyle style-side-entry
            {} $ |& $ {} (:padding-bottom 6)
          :schema $ quote String
        'style-side-open $ %{} 'CodeEntry
          :code $ quote $ defstyle style-side-open
            {} $ |& $ {} (:color |#ffffff) (:background-color "|var(--sidebar-active)") (:border-left-color "|var(--accent)")
          :schema $ quote String
        'style-side-row $ %{} 'CodeEntry
          :code $ quote $ defstyle style-side-row
            {}
              |& $ {} (:display :flex) (:align-items :center) (:height 22) (:padding-right 8) (:font-family "|var(--font-code)") (:font-size 12) (:white-space :nowrap) (:cursor :pointer) (:border-left "|2px solid transparent") (:transition "|background-color var(--ease)")
              |&:hover $ {} $ :background-color "|var(--sidebar-hover)"
          :schema $ quote String
        'style-side-toggle $ %{} 'CodeEntry
          :code $ quote $ defstyle style-side-toggle
            {} $ |& $ {} (:display :inline-block) (:width 14) (:flex-shrink 0) (:text-align :center) (:color "|var(--sidebar-text-2)") (:transition "|transform var(--ease)")
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc "|Left navigation.")
        :code $ quote $ ns app.comp.nav
          :require
            respo.core :refer $ defcomp div span <> keyed-> keyed-element keyed-component input event-value
            respo.css :refer $ defstyle
            app.types :refer $ Op NsInfo DefInfo EntryInfo
            app.program :refer $ sorted-values dynamic-ratio split-id lookup-def
            app.comp.graph :refer $ call-children
    'app.comp.panel $ %{} 'FileEntry
      :defs $ {}
        'comp-call-relations $ %{} 'CodeEntry
          :doc "|Compact sections showing Calls, Callers, and Referenced By links when present in IR metadata."
          :code $ quote $ defcomp comp-call-relations (program info next-idx)
            let
                calls $ :calls info
                callers $ :callers info
                referenced-by $ :referenced-by info
              if
                and (.empty? calls) (.empty? callers) (.empty? referenced-by)
                span $ {}
                div ({})
                  if (.empty? calls) (comp-empty) (comp-def-list program |Calls calls next-idx)
                  if (.empty? callers) (comp-empty) (comp-def-list program |Callers callers next-idx)
                  if (.empty? referenced-by) (comp-empty) (comp-def-list program "|Referenced By" referenced-by next-idx)
          :schema $ quote $ Fn app.types/Program app.types/DefInfo Number (-> respo.schema/Component)
        'comp-def-list $ %{} 'CodeEntry
          :doc "|Definitions as two-line cards: the namespace small and muted above, the name below; ids missing from the program are not clickable."
          :code $ quote $ defcomp comp-def-list (program title ids next-idx)
            div ({})
              div
                {} $ :class-name style-section-title
                <> $ str title "| (" (.len ids) "|)"
              if (.empty? ids)
                div $ {} (:class-name style-none) (:inner-text |None)
                keyed->
                  {} $ :class-name style-def-list
                  .map ids $ fn (id)
                    let
                        parts $ split-id id
                        known? $ .some? $ lookup-def program id
                      keyed-element id $ div
                        {} (:title id)
                          :class-name $ str-spaced style-ref-card $ if known? | style-ref-missing
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn Op $ -> Unit
                              -> Unit
                            if known?
                              d! $ Op :open next-idx id
                              , &unit
                        div $ {} (:class-name style-ref-ns)
                          :inner-text $ .unwrap-or (.get parts 0) |
                        div $ {} (:class-name style-ref-name)
                          :inner-text $ .unwrap-or (.get parts 1) id
          :schema $ quote $ Fn app.types/Program String (List String) Number (-> respo.schema/Component)
        'comp-empty $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-empty ()
            span $ {}
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-meta-pills $ %{} 'CodeEntry
          :doc "|Renders the definition layer badge and effect pills when present."
          :code $ quote $ defcomp comp-meta-pills (info)
            let
                layer $ :layer info
                features $ :features info
              if
                and (.none? layer) (.empty? features)
                span $ {}
                div
                  {} $ :class-name style-meta-pills
                  match layer
                    (:some name)
                      span $ {}
                        :class-name $ layer-pill-class name
                        :inner-text name
                        :title "|Typed-core layer"
                    (:none)
                      span $ {}
                  keyed->
                    {} $ :class-name style-meta-list
                    .map-indexed features $ fn (i feat)
                      let
                          label $ if (.starts-with? feat |:) feat $ str |: feat
                        keyed-element (str i |: label)
                          span $ {} (:class-name style-effect-pill) (:inner-text label) (:title "|Declared/inferred effect")
          :schema $ quote $ Fn app.types/DefInfo (-> respo.schema/Component)
        'comp-panel $ %{} 'CodeEntry
          :doc "|One definition: signature, doc, source with types, and its references in both directions."
          :code $ quote $ defcomp comp-panel (program idx id changed? inline-types? active? collapsed?)
            if collapsed?
              div
                {}
                  :data-panel $ str idx
                  :class-name style-strip
                  :title id
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :toggle-collapse id
                span $ {} (:class-name style-strip-text)
                  :inner-text $ .unwrap-or
                    .get (split-id id) 1
                    , id
              comp-panel-body program idx id changed? inline-types? active?
          :schema $ quote $ Fn app.types/Program Number String Bool Bool Bool Bool (-> respo.schema/Component) (:features :state)
        'comp-panel-body $ %{} 'CodeEntry
          :code $ quote $ defn comp-panel-body (program idx id changed? inline-types? active?)
            match (lookup-def program id)
              (:none)
                div
                  {} (:class-name style-panel)
                    :data-panel $ str idx
                  comp-panel-header idx id |missing false
                  div
                    {} $ :class-name style-note
                    <> "|This definition is not in the loaded file."
              (:some info)
                match
                  .get (:namespaces program) (:ns info)
                  (:none)
                    div
                      {} (:class-name style-panel)
                        :data-panel $ str idx
                      comp-panel-header idx id |missing false
                      div
                        {} $ :class-name style-note
                        <> "|This namespace is not in the loaded file."
                  (:some ns-info)
                    let
                        ctx $ CodeCtx :namespaces (:namespaces program) :ns-info ns-info :imports
                          ns-imports $ code->tree $ :code ns-info
                          , :types (:types info) :self id :next-idx (inc idx) :inline-types? inline-types?
                        users $ .unwrap-or
                          .get (:users program) id
                          []
                      div
                        {}
                          :data-panel $ str idx
                          :class-name $ str-spaced style-panel (if changed? style-panel-changed |) (if active? style-panel-active |)
                          :style $ {} $ :width (panel-width info)
                        comp-panel-header idx id (:head info) changed?
                        comp-meta-pills info
                        comp-signature info
                        comp-type-meta program info $ inc idx
                        if
                          .empty? $ :doc info
                          comp-empty
                          comp-md-block (:doc info)
                            {} $ :class-name style-doc
                        match (:error info)
                          (:some message)
                            div
                              {} $ :class-name style-error
                              <> message
                          (:none)
                            span $ {}
                        comp-code ctx $ :source info
                        comp-tests ctx $ :tests info
                        comp-call-relations program info $ inc idx
                        comp-def-list program |Uses (:deps info) (inc idx)
                        comp-def-list program "|Used by" users $ inc idx
          :schema $ quote $ Fn app.types/Program Number String Bool Bool Bool (-> respo.schema/Element) (:features :state)
        'comp-panel-header $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-panel-header (idx id head changed?)
            let
                parts $ split-id id
              div
                {} $ :class-name style-header
                div
                  {} $ :class-name style-title
                  span $ {} (:class-name style-title-ns)
                    :inner-text $ str
                      .unwrap-or (.get parts 0) |
                      , |/
                  span $ {} (:class-name style-title-name)
                    :inner-text $ .unwrap-or (.get parts 1) |
                if (.empty? head)
                  span $ {}
                  span $ {} (:class-name style-badge) (:inner-text head)
                if changed?
                  span $ {} (:class-name style-badge-changed) (:inner-text |updated)
                  span $ {}
                span $ {} (:class-name style-close) (:inner-text "|⇤") (:title "|Fold this panel")
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :toggle-collapse id
                span $ {} (:class-name style-close) (:inner-text "|×")
                  :title "|Close this and later panels (Esc closes the last)"
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :close idx
          :schema $ quote $ Fn Number String String Bool (-> respo.schema/Component)
        'comp-signature $ %{} 'CodeEntry
          :doc "|Declared schema and the type the compiler uses; Dynamic is highlighted."
          :code $ quote $ defcomp comp-signature (info)
            let
                schema $ :schema info
                inferred $ :type info
                row $ fn (label text)
                  fn-type $ Fn String String $ -> respo.schema/Element
                  div
                    {} $ :class-name style-sig-row
                    span $ {} (:class-name style-sig-label) (:inner-text label)
                    span $ {} (:inner-text text)
                      :class-name $ str-spaced style-sig-text $ if (.includes? text |Dynamic) style-sig-text-dynamic |
              div
                {} $ :class-name style-sig
                match schema
                  (:some text) (row |schema text)
                  (:none) (row |schema "|(none)")
                match inferred
                  (:some text)
                    if (= inferred schema)
                      span $ {}
                      row |type text
                  (:none)
                    span $ {}
          :schema $ quote $ Fn app.types/DefInfo (-> respo.schema/Component)
        'comp-tests $ %{} 'CodeEntry
          :doc "|Tests attached to the definition, each with its name and code; symbols link like in the source, without recorded types."
          :code $ quote $ defn comp-tests (ctx tests)
            if (.empty? tests)
              span $ {}
              div ({})
                div
                  {} $ :class-name style-section-title
                  <> $ str "|Tests (" (.len tests) "|)"
                keyed->
                  {} $ :class-name style-tests
                  .map tests $ fn (test)
                    keyed-element (:name test)
                      div
                        {} $ :class-name style-test
                        div
                          {} $ :class-name style-test-name
                          <> $ :name test
                        comp-code
                          assoc ctx :types $ {}
                          :source test
          :schema $ quote $ Fn CodeCtx (List TestInfo) (-> respo.schema/Element)
        'comp-type-meta $ %{} 'CodeEntry
          :doc "|Compact section showing implemented traits, trait implementors, and nominal shape when present."
          :code $ quote $ defcomp comp-type-meta (program info next-idx)
            let
                traits $ :traits info
                implementors $ :implementors info
                shape $ :shape info
                ns-name $ :ns info
              if
                and (.empty? traits) (.empty? implementors) (.none? shape)
                span $ {}
                div
                  {} $ :class-name style-type-meta
                  if (.empty? traits)
                    span $ {}
                    div
                      {} $ :class-name style-sig-row
                      span $ {} (:class-name style-sig-label) (:inner-text |traits)
                      keyed->
                        {} $ :class-name style-meta-list
                        .map-indexed traits $ fn (i name)
                          keyed-element (str i |: name) (render-meta-ref program ns-name next-idx name)
                  if (.empty? implementors)
                    span $ {}
                    div
                      {} $ :class-name style-sig-row
                      span $ {} (:class-name style-sig-label) (:inner-text |impls)
                      keyed->
                        {} $ :class-name style-meta-list
                        .map-indexed implementors $ fn (i name)
                          keyed-element (str i |: name) (render-meta-ref program ns-name next-idx name)
                  match shape
                    (:none)
                      span $ {}
                    (:some shape-info)
                      div
                        {} $ :class-name style-sig-row
                        span $ {} (:class-name style-sig-label)
                          :inner-text $ :kind shape-info
                        keyed->
                          {} $ :class-name style-shape-items
                          .map-indexed (:items shape-info)
                            fn (i item)
                              keyed-element
                                str i |: $ :name item
                                div
                                  {} $ :class-name style-shape-item
                                  if
                                    = (:kind shape-info) |union
                                    render-shape-text program ns-name next-idx (:name item) style-shape-name
                                    span $ {} (:class-name style-shape-name)
                                      :inner-text $ :name item
                                  if
                                    .empty? $ :detail item
                                    span $ {}
                                    render-shape-text program ns-name next-idx (:detail item) style-shape-detail
          :schema $ quote $ Fn app.types/Program app.types/DefInfo Number (-> respo.schema/Component)
        'layer-pill-class $ %{} 'CodeEntry
          :code $ quote $ defn layer-pill-class (layer)
            cond
                = layer |static-core
                , style-layer-static
              (= layer |js-ffi-boundary) style-layer-ffi
              (= layer |dynamic-boundary) style-layer-dynamic
              true style-meta-pill
          :schema $ quote $ Fn String (-> String)
        'panel-width $ %{} 'CodeEntry
          :doc "|Panel width in pixels from the longest line of the formatted source: 640 by default, narrower only for clearly short code, wider up to 880 for long lines."
          :code $ quote $ defn panel-width (info)
            let
                longest $ foldl
                  .split
                    format-cirru $ [] $ code->tree (:source info)
                    , &newline
                  , 0 $ fn (acc line)
                    if
                      > (.len line) acc
                      .len line
                      , acc
                estimate $ + 96 $ * 8.6 longest
              cond
                  < longest 36
                  , 480
                (< estimate 640) 640
                (> estimate 880) 880
                true $ .round estimate
          :schema $ quote $ Fn app.types/DefInfo (-> Number)
        'render-meta-ref $ %{} 'CodeEntry
          :code $ quote $ defn render-meta-ref (program ns-name next-idx name)
            match (resolve-type-ref program ns-name name)
              (:some target)
                span $ {} (:class-name style-meta-link) (:inner-text name)
                  :title $ str "|Open " target
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :open next-idx target
              (:none)
                span $ {} (:class-name style-meta-pill) (:inner-text name)
          :schema $ quote $ Fn app.types/Program String Number String (-> respo.schema/Element)
        'render-shape-text $ %{} 'CodeEntry
          :code $ quote $ defn render-shape-text (program ns-name next-idx text class-name)
            let
                segments $ shape-detail-segments program ns-name text
                has-link? $ .any? segments $ fn (seg)
                  .some? $ :target seg
              if has-link?
                create-keyed-element :span
                  {} $ :class-name class-name
                  .map-indexed segments $ fn (i seg)
                    keyed-element
                      str i |: $ :text seg
                      match (:target seg)
                        (:some target)
                          span $ {} (:class-name style-shape-link)
                            :inner-text $ :text seg
                            :title $ str "|Open " target
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn Op $ -> Unit
                                -> Unit
                              d! $ Op :open next-idx target
                        (:none)
                          span $ {} $ :inner-text (:text seg)
                span $ {} (:class-name class-name) (:inner-text text)
          :schema $ quote $ Fn app.types/Program String Number String String (-> respo.schema/Element)
        'style-badge $ %{} 'CodeEntry
          :code $ quote $ defstyle style-badge
            {} $ |& $ {} (:font-size 11) (:padding "|0 6px") (:margin-left 8) (:border-radius "|var(--radius-chip)") (:color "|var(--text-2)") (:background-color "|var(--surface-2)") (:font-family "|var(--font-code)") (:flex-shrink 0)
          :schema $ quote String
        'style-badge-changed $ %{} 'CodeEntry
          :code $ quote $ defstyle style-badge-changed
            {} $ |& $ {} (:font-size 11) (:padding "|0 6px") (:margin-left 8) (:border-radius "|var(--radius-chip)") (:color "|var(--ok)") (:background-color "|color-mix(in srgb, var(--ok) 14%, transparent)") (:flex-shrink 0)
          :schema $ quote String
        'style-close $ %{} 'CodeEntry
          :code $ quote $ defstyle style-close
            {}
              |& $ {} (:cursor :pointer) (:color "|var(--text-3)") (:width 20) (:height 20) (:display :inline-flex) (:align-items :center) (:justify-content :center) (:border-radius "|var(--radius)") (:font-size 14) (:flex-shrink 0)
              |&:hover $ {} (:color "|var(--text)") (:background-color "|var(--surface-2)")
          :schema $ quote String
        'style-def-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-def-list
            {} $ |& $ {} (:display :flex) (:flex-wrap :wrap) (:gap 6)
          :schema $ quote String
        'style-doc $ %{} 'CodeEntry
          :code $ quote $ defstyle style-doc
            {} $ |& $ {} (:color "|var(--text-2)") (:font-size 13) (:margin "|4px 0 8px")
          :schema $ quote String
        'style-effect-pill $ %{} 'CodeEntry
          :code $ quote $ defstyle style-effect-pill
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:line-height |18px) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--type)") (:background-color "|var(--surface-2)") (:border "|1px solid var(--border)")
          :schema $ quote String
        'style-error $ %{} 'CodeEntry
          :code $ quote $ defstyle style-error
            {} $ |& $ {} (:color "|var(--danger)") (:font-size 12) (:white-space :pre-wrap) (:margin "|4px 0")
          :schema $ quote String
        'style-header $ %{} 'CodeEntry
          :code $ quote $ defstyle style-header
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 4) (:position :sticky) (:top 0) (:background-color "|var(--surface)") (:padding "|10px 0 8px") (:z-index 2)
          :schema $ quote String
        'style-layer-dynamic $ %{} 'CodeEntry
          :code $ quote $ defstyle style-layer-dynamic
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:line-height |18px) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--dynamic)")
              :background-color "|color-mix(in srgb, var(--dynamic) 10%, transparent)"
              :border "|1px solid color-mix(in srgb, var(--dynamic) 35%, transparent)"
          :schema $ quote String
        'style-layer-ffi $ %{} 'CodeEntry
          :code $ quote $ defstyle style-layer-ffi
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:line-height |18px) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--accent)") (:background-color "|var(--accent-soft)")
              :border "|1px solid color-mix(in srgb, var(--accent) 35%, transparent)"
          :schema $ quote String
        'style-layer-static $ %{} 'CodeEntry
          :code $ quote $ defstyle style-layer-static
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:line-height |18px) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--ok)") (:background-color "|color-mix(in srgb, var(--ok) 10%, transparent)")
              :border "|1px solid color-mix(in srgb, var(--ok) 35%, transparent)"
          :schema $ quote String
        'style-meta-link $ %{} 'CodeEntry
          :code $ quote $ defstyle style-meta-link
            {}
              |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:line-height |18px) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--accent)") (:background-color "|var(--accent-soft)") (:border "|1px solid transparent") (:cursor :pointer)
              |&:hover $ {} $ :border-color "|var(--accent)"
          :schema $ quote String
        'style-meta-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-meta-list
            {} $ |& $ {} (:display :flex) (:flex-wrap :wrap) (:gap 4) (:flex 1) (:min-width 0)
          :schema $ quote String
        'style-meta-pill $ %{} 'CodeEntry
          :code $ quote $ defstyle style-meta-pill
            {} $ |& $ {} (:font-family "|var(--font-code)") (:font-size 11) (:line-height |18px) (:padding "|0 6px") (:border-radius "|var(--radius-chip)") (:color "|var(--text-2)") (:background-color "|var(--surface-2)") (:border "|1px solid var(--border)")
          :schema $ quote String
        'style-meta-pills $ %{} 'CodeEntry
          :code $ quote $ defstyle style-meta-pills
            {} $ |& $ {} (:display :flex) (:flex-wrap :wrap) (:align-items :center) (:gap 6) (:margin "|0 0 8px")
          :schema $ quote String
        'style-none $ %{} 'CodeEntry
          :code $ quote $ defstyle style-none
            {} $ |& $ {} (:font-size 12) (:color "|var(--text-3)")
          :schema $ quote String
        'style-note $ %{} 'CodeEntry
          :code $ quote $ defstyle style-note
            {} $ |& $ {} (:color "|var(--text-3)") (:font-size 13)
          :schema $ quote String
        'style-panel $ %{} 'CodeEntry
          :code $ quote $ defstyle style-panel
            {} $ |& $ {} (:width 640) (:flex-shrink 0) (:overflow :auto) (:padding "|0 16px 40px") (:border-right "|1px solid var(--border)") (:background-color "|var(--surface)") (:border-top "|2px solid transparent") (:animation "|viewer-enter var(--ease-enter)") (:transition "|border-color var(--ease)")
          :schema $ quote String
        'style-panel-active $ %{} 'CodeEntry
          :code $ quote $ defstyle style-panel-active
            {} $ |& $ {} (:border-top-color "|var(--accent)")
          :schema $ quote String
        'style-panel-changed $ %{} 'CodeEntry
          :code $ quote $ defstyle style-panel-changed
            {} $ |& $ {} (:box-shadow "|inset 3px 0 0 var(--ok)") (:animation "|viewer-flash 1.2s ease-out")
          :schema $ quote String
        'style-ref-card $ %{} 'CodeEntry
          :code $ quote $ defstyle style-ref-card
            {}
              |& $ {} (:max-width |100%) (:padding "|3px 8px") (:border "|1px solid var(--border)") (:border-radius "|var(--radius)") (:cursor :pointer) (:font-family "|var(--font-code)")
                :transition "|border-color var(--ease), background-color var(--ease)"
              |&:hover $ {} (:border-color "|var(--accent)") (:background-color "|var(--accent-soft)")
          :schema $ quote String
        'style-ref-missing $ %{} 'CodeEntry
          :code $ quote $ defstyle style-ref-missing
            {}
              |& $ {} (:cursor :default) (:opacity |0.6)
              |&:hover $ {} (:border-color "|var(--border)") (:background-color :transparent)
          :schema $ quote String
        'style-ref-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-ref-name
            {} $ |& $ {} (:font-size 13) (:line-height |18px) (:color "|var(--accent)") (:overflow :hidden) (:text-overflow :ellipsis) (:white-space :nowrap)
          :schema $ quote String
        'style-ref-ns $ %{} 'CodeEntry
          :code $ quote $ defstyle style-ref-ns
            {} $ |& $ {} (:font-size 10) (:line-height |14px) (:color "|var(--text-2)") (:overflow :hidden) (:text-overflow :ellipsis) (:white-space :nowrap)
          :schema $ quote String
        'style-section-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-section-title
            {} $ |& $ {} (:font-size 11) (:color "|var(--text-3)") (:margin "|16px 0 4px") (:text-transform :uppercase) (:letter-spacing |0.06em) (:font-weight 600)
          :schema $ quote String
        'style-shape-detail $ %{} 'CodeEntry
          :code $ quote $ defstyle style-shape-detail
            {} $ |& $ {} (:color "|var(--type)")
          :schema $ quote String
        'style-shape-item $ %{} 'CodeEntry
          :code $ quote $ defstyle style-shape-item
            {} $ |& $ {} (:display :flex) (:align-items :baseline) (:gap 6) (:line-height |18px) (:overflow-wrap :anywhere)
          :schema $ quote String
        'style-shape-items $ %{} 'CodeEntry
          :code $ quote $ defstyle style-shape-items
            {} $ |& $ {} (:display :flex) (:flex-direction :column) (:gap 2) (:flex 1) (:min-width 0)
          :schema $ quote String
        'style-shape-link $ %{} 'CodeEntry
          :code $ quote $ defstyle style-shape-link
            {}
              |& $ {} (:color "|var(--accent)") (:cursor :pointer) (:text-decoration :underline) (:text-decoration-color "|var(--accent-soft)") (:text-underline-offset |2px)
              |&:hover $ {} $ :text-decoration-color "|var(--accent)"
          :schema $ quote String
        'style-shape-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-shape-name
            {} $ |& $ {} (:color "|var(--text)")
          :schema $ quote String
        'style-sig $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sig
            {} $ |& $ {} (:margin "|0 0 8px") (:font-family "|var(--font-code)") (:font-size 12)
          :schema $ quote String
        'style-sig-label $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sig-label
            {} $ |& $ {} (:display :inline-block) (:width 56) (:flex-shrink 0) (:color "|var(--text-3)")
          :schema $ quote String
        'style-sig-row $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sig-row
            {} $ |& $ {} (:display :flex) (:line-height |18px)
          :schema $ quote String
        'style-sig-text $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sig-text
            {} $ |& $ {} (:color "|var(--type)") (:white-space :pre-wrap) (:min-width 0)
          :schema $ quote String
        'style-sig-text-dynamic $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sig-text-dynamic
            {} $ |& $ {} (:color "|var(--dynamic)")
          :schema $ quote String
        'style-strip $ %{} 'CodeEntry
          :code $ quote $ defstyle style-strip
            {}
              |& $ {} (:width 28) (:flex-shrink 0) (:cursor :pointer) (:border-right "|1px solid var(--border)") (:background-color "|var(--surface)") (:display :flex) (:justify-content :center) (:padding-top 12) (:animation "|viewer-fade var(--ease)") (:transition "|background-color var(--ease)")
              |&:hover $ {} $ :background-color "|var(--surface-2)"
          :schema $ quote String
        'style-strip-text $ %{} 'CodeEntry
          :code $ quote $ defstyle style-strip-text
            {} $ |& $ {} (:writing-mode :vertical-rl) (:font-family "|var(--font-code)") (:font-size 12) (:color "|var(--text-2)") (:white-space :nowrap)
          :schema $ quote String
        'style-test $ %{} 'CodeEntry
          :code $ quote $ defstyle style-test
            {} $ |& $ {} (:border "|1px solid var(--border)") (:border-radius "|var(--radius)") (:padding "|4px 8px 2px")
              :background-color "|color-mix(in srgb, var(--surface-2) 45%, transparent)"
          :schema $ quote String
        'style-test-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-test-name
            {}
              |& $ {} (:font-family "|var(--font-code)") (:font-size 12) (:color "|var(--ok)")
              |&::before $ {} (:content "|\"✓ \"") (:color "|var(--text-3)")
          :schema $ quote String
        'style-tests $ %{} 'CodeEntry
          :code $ quote $ defstyle style-tests
            {} $ |& $ {} (:display :flex) (:flex-direction :column) (:gap 6)
          :schema $ quote String
        'style-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-title
            {} $ |& $ {} (:font-family "|var(--font-code)") (:min-width 0) (:overflow :hidden) (:text-overflow :ellipsis) (:white-space :nowrap) (:margin-right :auto)
          :schema $ quote String
        'style-title-name $ %{} 'CodeEntry
          :code $ quote $ defstyle style-title-name
            {} $ |& $ {} (:font-size 15) (:font-weight 600) (:color "|var(--text)")
          :schema $ quote String
        'style-title-ns $ %{} 'CodeEntry
          :code $ quote $ defstyle style-title-ns
            {} $ |& $ {} (:font-size 12) (:color "|var(--text-2)")
          :schema $ quote String
        'style-type-meta $ %{} 'CodeEntry
          :code $ quote $ defstyle style-type-meta
            {} $ |& $ {} (:margin "|0 0 10px") (:padding "|6px 8px") (:border "|1px solid var(--border)") (:border-radius "|var(--radius)") (:background-color "|var(--bg)") (:font-family "|var(--font-code)") (:font-size 12) (:display :flex) (:flex-direction :column) (:gap 6)
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc "|A definition panel in the panel stack.")
        :code $ quote $ ns app.comp.panel
          :require
            respo.core :refer $ defcomp div span <> keyed-> keyed-element create-keyed-element
            respo.css :refer $ defstyle
            respo-md.comp.md :refer $ comp-md-block
            app.types :refer $ Op CodeCtx TestInfo
            app.program :refer $ lookup-def split-id ns-imports code->tree resolve-type-ref shape-detail-segments
            app.comp.code :refer $ comp-code
    'app.comp.prompt $ %{} 'FileEntry
      :defs $ {}
        'comp-prompt $ %{} 'CodeEntry
          :doc "|Drawer for writing a question; the composed prompt is previewed and copied to the clipboard."
          :code $ quote $ defcomp comp-prompt (text prefs copied-at)
            div
              {} $ :class-name style-drawer
              div
                {} $ :class-name style-drawer-side
                textarea $ {} (:class-name style-question)
                  :value $ :prompt-draft prefs
                  :placeholder "|Ask about the open definitions…"
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn Op $ -> Unit
                      -> Unit
                    d! $ Op :prompt-draft $ event-value e
                div
                  {} $ :class-name style-drawer-actions
                  span $ {} (:class-name style-copy) (:inner-text "|Copy prompt")
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      browser/clipboard-write-text! text
                      d! $ Op :copied $ shared/now-ms
                  span $ {} (:class-name style-option)
                    :inner-text $ if (:prompt-source? prefs) "|☑ Include source" "|☐ Include source"
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :toggle-prompt-source
                  if (> copied-at 0)
                    span $ {} (:class-name style-copied) (:inner-text |Copied)
                    span $ {}
                  span $ {} (:class-name style-option) (:inner-text |Close)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn Op $ -> Unit
                        -> Unit
                      d! $ Op :toggle-prompt
              pre $ {} (:class-name style-preview) (:inner-text text)
          :schema $ quote $ Fn String app.types/Prefs Number (-> respo.schema/Component) (:features :js-ffi)
        'style-copied $ %{} 'CodeEntry
          :code $ quote $ defstyle style-copied
            {} $ |& $ {} (:font-size 12) (:color "|var(--ok)")
          :schema $ quote String
        'style-copy $ %{} 'CodeEntry
          :code $ quote $ defstyle style-copy
            {} $ |& $ {} (:padding "|0 12px") (:height 24) (:display :inline-flex) (:align-items :center) (:border-radius "|var(--radius)") (:background-color "|var(--accent)") (:color |#ffffff) (:cursor :pointer) (:font-size 13)
          :schema $ quote String
        'style-drawer $ %{} 'CodeEntry
          :code $ quote $ defstyle style-drawer
            {} $ |& $ {} (:height 280) (:flex-shrink 0) (:display :flex) (:border-top "|1px solid var(--border)") (:background-color "|var(--surface)")
          :schema $ quote String
        'style-drawer-actions $ %{} 'CodeEntry
          :code $ quote $ defstyle style-drawer-actions
            {} $ |& $ {} (:display :flex) (:align-items :center) (:gap 12) (:padding-top 8)
          :schema $ quote String
        'style-drawer-side $ %{} 'CodeEntry
          :code $ quote $ defstyle style-drawer-side
            {} $ |& $ {} (:width 420) (:display :flex) (:flex-direction :column) (:padding 12) (:border-right "|1px solid var(--border)")
          :schema $ quote String
        'style-option $ %{} 'CodeEntry
          :code $ quote $ defstyle style-option
            {}
              |& $ {} (:font-size 12) (:cursor :pointer) (:color "|var(--text-2)") (:user-select :none)
              |&:hover $ {} $ :color "|var(--text)"
          :schema $ quote String
        'style-preview $ %{} 'CodeEntry
          :code $ quote $ defstyle style-preview
            {} $ |& $ {} (:flex 1) (:margin 0) (:padding 12) (:overflow :auto) (:font-size 12) (:line-height |18px) (:color "|var(--text-2)") (:white-space :pre-wrap) (:font-family "|var(--font-code)") (:background-color "|var(--bg)")
          :schema $ quote String
        'style-question $ %{} 'CodeEntry
          :code $ quote $ defstyle style-question
            {}
              |& $ {} (:flex 1) (:resize :none) (:padding 8) (:font-size 13) (:border "|1px solid var(--border)") (:border-radius "|var(--radius)") (:outline :none) (:font-family :inherit) (:color "|var(--text)") (:background-color "|var(--surface)")
              |&:focus $ {} $ :border-color "|var(--accent)"
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc "|Prompt drawer.")
        :code $ quote $ ns app.comp.prompt
          :require
            respo.core :refer $ defcomp div span pre textarea event-value
            respo.css :refer $ defstyle
            app.types :refer $ Op
            js-ffi.browser :as browser
            js-ffi.shared :as shared
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :schema $ quote Bool
        'site $ %{} 'CodeEntry
          :code $ quote $ def site
            {} (:dev-ui |http://localhost:8100/main.css) (:title "|Calcit Viewer") (:icon |http://cdn.tiye.me/logo/cirru.png) (:storage-key |calcit-viewer)
          :schema $ quote $ Map Tag String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.config
    'app.loader $ %{} 'FileEntry
      :defs $ {}
        'FileHost $ %{} 'CodeEntry
          :code $ quote $ deftrait FileHost (:name 'String)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'FileInputHost $ %{} 'CodeEntry
          :code $ quote $ deftrait FileInputHost
            :files $ JsNullish app.loader/FileListHost
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'FileListHost $ %{} 'CodeEntry
          :code $ quote $ deftrait FileListHost
            .item! $ Fn app.loader/FileListHost Number $ -> (JsNullish app.loader/FileHost)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :item! |item
          :schema $ quote Trait
        'FileReaderHost $ %{} 'CodeEntry
          :code $ quote $ deftrait FileReaderHost
            :result $ JsNullish String
            :onload $ JsNullish $ Fn js-ffi.browser/EventHost (-> Unit)
            :onerror $ JsNullish $ Fn js-ffi.browser/EventHost (-> Unit)
            .read-as-text! $ Fn app.loader/FileReaderHost app.loader/FileHost $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :read-as-text! |readAsText
            :writable $ #{} :onerror :onload
          :schema $ quote Trait
        'cache-key $ %{} 'CodeEntry (:doc "|localStorage key for the last loaded file text.")
          :code $ quote $ def cache-key |calcit-viewer-source
          :schema $ quote String
        'check-resumable! $ %{} 'CodeEntry
          :doc "|Offers to resume the file watched in an earlier visit."
          :code $ quote $ defn check-resumable! (d!)
            let
                f $ js-cast stored_name $ Fn
                  Fn JsValue (-> Unit) (:features :io :js-ffi :state)
                  -> Unit
                  :features :js-ffi
              f $ fn (file-name)
                d! $ Op :resumable $ expect-string |file-name file-name
            , &unit
          :schema $ quote $ Fn
            Fn Op (-> Unit) (:features :io :state)
            -> Unit
            :features :io :js-ffi :state
        'load-from-query! $ %{} 'CodeEntry
          :doc "|Loads a program from ?repo= or ?url= query parameters when present; returns true if triggered."
          :code $ quote $ defn load-from-query! (d!)
            let
                read-fn $ js-cast read_url_search $ Fn (-> String) (:features :js-ffi)
                query $ parse-url-query $ read-fn
              match (url-query-spec query)
                (:some spec)
                  do
                    d! $ Op :remote-input spec
                    load-remote-with-target! spec (:ns query) (:def query) d!
                    , true
                (:none) false
          :schema $ quote $ Fn
            Fn Op (-> Unit) (:features :io :js-ffi :state)
            -> Bool
            :features :io :js-ffi :state
        'load-remote! $ %{} 'CodeEntry
          :doc "|Fetches a remote GitHub repo or raw URL into the viewer with main/master 404 fallback."
          :code $ quote $ defn load-remote! (spec d!) (load-remote-with-target! spec None None d!)
          :schema $ quote $ Fn String
            Fn Op (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'load-remote-with-target! $ %{} 'CodeEntry
          :doc "|Fetches a remote GitHub repo or raw URL and focuses the requested ns/def target after loading."
          :code $ quote $ defn load-remote-with-target! (spec target-ns target-def d!)
            let
                trimmed $ .trim spec
              match (normalize-remote-urls trimmed)
                (:err message)
                  d! $ Op :error message
                (:ok urls)
                  let
                      f $ js-cast fetch_candidates $ Fn String
                        Fn String String (-> Unit) (:features :io :js-ffi :state)
                        Fn String (-> Unit) (:features :io :js-ffi :state)
                        -> Unit
                        :features :js-ffi
                    d! $ Op :loading trimmed
                    f (.join-string urls &newline)
                      fn (text _url) (load-text-with-target! text trimmed target-ns target-def d!)
                      fn (message)
                        d! $ Op :error message
            , &unit
          :schema $ quote $ Fn String (Option String) (Option String)
            Fn Op (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'load-text! $ %{} 'CodeEntry
          :doc "|Parses file text into a Program and dispatches it; keeps small files for the next visit."
          :code $ quote $ defn load-text! (text file-name d!) (load-text-with-target! text file-name None None d!)
          :schema $ quote $ Fn String String
            Fn Op (-> Unit) (:features :io :state)
            -> Unit
            :features :io :js-ffi :state
        'load-text-with-target! $ %{} 'CodeEntry
          :doc "|Parses file text into a Program, dispatches it, and focuses the requested ns/def target when present."
          :code $ quote $ defn load-text-with-target! (text file-name target-ns target-def d!)
            match (try-parse-program text)
              (:ok program)
                do
                  d! $ Op :load program file-name $ shared/now-ms
                  match (resolve-query-target program target-ns target-def)
                    (:some target-id)
                      d! $ Op :focus target-id
                    (:none) &unit
                  match
                    try-js $ if
                      < (.len text) 4000000
                      browser/storage-set! cache-key $ str file-name &newline text
                      browser/storage-remove! cache-key
                    (:ok _) &unit
                    (:err message) (println "|Skipped caching the file text:" message)
                  , &unit
              (:err message)
                d! $ Op :error message
            , &unit
          :schema $ quote $ Fn String String (Option String) (Option String)
            Fn Op (-> Unit) (:features :io :state)
            -> Unit
            :features :io :js-ffi :state
        'on-file-change $ %{} 'CodeEntry (:doc "|Reads the picked file with FileReader.")
          :code $ quote $ defn on-file-change (e d!)
            let
                event-host $ js-cast (:event e) 'js-ffi.browser/EventHost
                target $ js-cast event-host.:target 'app.loader/FileInputHost
                raw-files target.:files
              when (js-present? raw-files)
                let
                    files $ js-cast raw-files 'app.loader/FileListHost
                    maybe-file $ .item! files 0
                  when (js-present? maybe-file)
                    let
                        file $ js-cast maybe-file 'app.loader/FileHost
                        filename file.:name
                        reader $ js-cast (calcit.js/new js/FileReader) 'app.loader/FileReaderHost
                      d! $ Op :loading filename
                      calcit.js/set! reader.:onload $ fn (_event)
                        let
                            result reader.:result
                          if (js-present? result)
                            load-text! (expect-string |FileReader.result result) filename d!
                            d! $ Op :error $ str "|Failed to read " filename
                      calcit.js/set! reader.:onerror $ fn (_event)
                        d! $ Op :error $ str "|Failed to read " filename
                      .read-as-text! reader file
            , &unit
          :schema $ quote $ Fn respo.schema/RespoEvent
            Fn Op $ -> Unit
            -> Unit
            :features :io :js-ffi :state
        'restore-cached! $ %{} 'CodeEntry
          :doc "|Loads the file text kept by `load-text!`, if any."
          :code $ quote $ defn restore-cached! (d!)
            match (browser/storage-get cache-key)
              (:some raw)
                match (.find-index raw &newline)
                  (:some idx)
                    load-text!
                      .slice raw (inc idx) None
                      .slice raw 0 $ Some idx
                      , d!
                  (:none) &unit
              (:none) &unit
          :schema $ quote $ Fn
            Fn Op (-> Unit) (:features :io :state)
            -> Unit
            :features :io :js-ffi :state
        'resume-watch! $ %{} 'CodeEntry
          :doc "|Resumes the stored file handle; the browser asks for read permission."
          :code $ quote $ defn resume-watch! (d!)
            let
                f $ js-cast resume_watch $ Fn
                  Fn String String $ -> Unit
                  Fn String $ -> Unit
                  Fn JsValue (-> Unit) (:features :js-ffi)
                  -> Unit
                  :features :js-ffi
              f (watch-on-text d!) (watch-on-error d!)
                fn (file-name)
                  d! $ Op :watching $ expect-string |file-name file-name
            , &unit
          :schema $ quote $ Fn
            Fn Op $ -> Unit
            -> Unit
            :features :io :js-ffi :state
        'stop-watch! $ %{} 'CodeEntry
          :code $ quote $ defn stop-watch! (d!)
            let
                f $ js-cast stop_watch $ Fn (-> Unit) (:features :js-ffi)
              f
              d! $ Op :stop-watching
          :schema $ quote $ Fn
            Fn Op $ -> Unit
            -> Unit
            :features :js-ffi
        'supports-watch? $ %{} 'CodeEntry
          :code $ quote $ defn supports-watch? ()
            let
                f $ js-cast supports_watch $ Fn (-> JsValue) (:features :js-ffi)
              expect-bool |supports-watch $ f
          :schema $ quote $ Fn (-> Bool) (:features :js-ffi)
        'sync-url-target! $ %{} 'CodeEntry
          :doc "|Keeps ?ns= and ?def= in sync with the active definition via history.replaceState when viewing a remote repo."
          :code $ quote $ defn sync-url-target! (file-name target-id)
            let
                read-fn $ js-cast read_url_search $ Fn (-> String) (:features :js-ffi)
                replace-fn $ js-cast replace_url_search $ Fn String (-> Unit) (:features :js-ffi)
              match
                build-target-query (read-fn) file-name target-id
                (:some next-search) (replace-fn next-search)
                (:none) &unit
          :schema $ quote $ Fn String (Option String) (-> Unit) (:features :js-ffi)
        'watch! $ %{} 'CodeEntry
          :doc "|Picks a file and reloads it whenever it changes on disk."
          :code $ quote $ defn watch! (d!)
            let
                f $ js-cast pick_and_watch $ Fn
                  Fn String String $ -> Unit
                  Fn String $ -> Unit
                  Fn JsValue (-> Unit) (:features :js-ffi)
                  -> Unit
                  :features :js-ffi
              f (watch-on-text d!) (watch-on-error d!)
                fn (file-name)
                  d! $ Op :watching $ expect-string |file-name file-name
            , &unit
          :schema $ quote $ Fn
            Fn Op $ -> Unit
            -> Unit
            :features :io :js-ffi :state
        'watch-on-error $ %{} 'CodeEntry
          :code $ quote $ defn watch-on-error (d!)
            fn (message)
              d! $ Op :error $ str "|Watching failed: " message
          :schema $ quote $ Fn
            Fn Op $ -> Unit
            -> $ Fn String $ -> Unit
        'watch-on-text $ %{} 'CodeEntry
          :code $ quote $ defn watch-on-text (d!)
            fn (text file-name) (load-text! text file-name d!)
          :schema $ quote $ Fn
            Fn Op $ -> Unit
            -> $ Fn String String $ -> Unit
            :features :io :state
      :ns $ %{} 'NsEntry (:doc "|Reading program files picked by the user.")
        :code $ quote $ ns app.loader
          :require
            app.types :refer $ Op
            app.program :refer $ try-parse-program normalize-remote-urls parse-url-query url-query-spec resolve-query-target build-target-query
            js-ffi.browser :as browser
            js-ffi.shared :as shared
            js-ffi.contract :refer $ expect-string expect-bool
            |../src/file-watch.mjs :refer $ pick_and_watch resume_watch stop_watch stored_name supports_watch
            |../src/remote-load.mjs :refer $ fetch_candidates read_url_search replace_url_search
    'app.main $ %{} 'FileEntry
      :defs $ {}
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store updater/store
          :schema $ quote $ Ref app.types/Store
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op)
            let
                prev-active $ :active @*store
                focus-fn $ js-cast focus_later $ Fn String (-> Unit) (:features :js-ffi)
                reveal-fn $ js-cast reveal_panel $ Fn Number (-> Unit) (:features :js-ffi)
              reset! *store $ updater/updater @*store op
              render-app!
              if
                .some? $ :program @*store
                sync-url-target! (:file-name @*store) (updater/active-def-id @*store)
                , &unit
              match op
                (:palette-open) (focus-fn |#palette-input)
                (:activate idx) (reveal-fn idx)
                (:open idx id) (reveal-fn idx)
                _ $ if
                  not= (:active @*store) prev-active
                  reveal-fn $ :active @*store
                  , &unit
              , &unit
          :schema $ quote $ Fn Op (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            let
                listen-fn $ js-cast listen_keys $ Fn
                  Fn String (-> Unit) (:features :io :js-ffi :state)
                  -> Unit
                  :features :js-ffi
                tooltips-fn $ js-cast install_tooltips $ Fn (-> Unit) (:features :js-ffi)
                sunburst-fn $ js-cast install_sunburst $ Fn
                  Fn JsValue (-> Unit) (:features :io :js-ffi :state)
                  -> Unit
                  :features :js-ffi
                prefs-restored? $ restore-prefs!
              println "|Running mode:" $ if config/dev? |dev |release
              if config/dev? (calcit.js/load-console-formatter!) &unit
              render-app!
              if (load-from-query! dispatch!) &unit $ restore-cached! dispatch!
              check-resumable! dispatch!
              listen-fn on-key!
              tooltips-fn
              sunburst-fn $ fn (id)
                dispatch! $ Op :focus $ expect-string |sunburst-id id
              when prefs-restored?
                browser/set-before-unload! $ fn (event) (persist-prefs!)
                browser/document-add-event-listener! |visibilitychange $ fn (event)
                  match (browser/visibility-state)
                    (:hidden) (persist-prefs!)
                    _ &unit
              println "|App started."
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ defn mount-target ()
            match (browser/query-selector |.app)
              (:some el) (narrow-element el)
              (:none) (raise "|Missing .app mount target")
          :schema $ quote $ Fn (-> respo.dom/DomElement) (:features :js-ffi)
        'on-key! $ %{} 'CodeEntry
          :doc "|Global shortcuts from the design language: ⌘K or / search, Esc close, Alt+←/→ history, [ ] switch panel, ⌘B sidebar, 1-3 views, T inline types."
          :code $ quote $ defn on-key! (combo)
            let
                store @*store
                size $ .len $ :stack (:prefs store)
                active $ :active store
                palette? $ .some? $ :palette store
              cond
                  or (= combo |mod+k) (= combo |/)
                  dispatch! $ Op :palette-open
                (= combo |escape)
                  cond
                    palette? $ dispatch! $ Op :palette-close
                    (> size 0)
                      dispatch! $ Op :close $ dec size
                    true &unit
                palette? &unit
                (= combo |alt+arrowleft)
                  dispatch! $ Op :back
                (= combo |alt+arrowright)
                  dispatch! $ Op :forward
                (= combo |[)
                  if (> active 0)
                    dispatch! $ Op :activate $ dec active
                    , &unit
                (= combo |])
                  if
                    < active $ dec size
                    dispatch! $ Op :activate $ inc active
                    , &unit
                (= combo |mod+b)
                  dispatch! $ Op :toggle-nav
                (= combo |1)
                  dispatch! $ Op :view :code
                (= combo |2)
                  dispatch! $ Op :view :tree
                (= combo |3)
                  dispatch! $ Op :view :sunburst
                (= combo |t)
                  dispatch! $ Op :toggle-inline-types
                true &unit
          :schema $ quote $ Fn String (-> Unit) (:features :io :js-ffi :state)
        'persist-prefs! $ %{} 'CodeEntry
          :code $ quote $ defn persist-prefs! ()
            browser/storage-set! prefs-key $ format-cirru-edn $ :prefs @*store
          :schema $ quote $ Fn (-> Unit) (:features :js-ffi :state)
        'prefs-key $ %{} 'CodeEntry
          :code $ quote $ def prefs-key |calcit-viewer-prefs
          :schema $ quote String
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            let
                hud-ok! $ js-cast hud! $ Fn String String (-> Unit) (:features :js-ffi)
                hud-err! $ js-cast hud! $ Fn String JsObject (-> Unit) (:features :js-ffi)
              if (js-nullish? build-errors)
                do (clear-cache!) (render-app!) (hud-ok! |ok~ |Ok)
                hud-err! |error build-errors
              , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            with-memo-frame $ fn () $ render! (mount-target) (comp-container @*store)
              fn (op) (dispatch! op)
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'restore-prefs! $ %{} 'CodeEntry
          :doc "|Restores view preferences; returns false when stored data is unreadable so automatic saving stays disabled."
          :code $ quote $ defn restore-prefs! ()
            match (browser/storage-get prefs-key)
              (:some raw)
                match (try-parse-cirru-edn-as raw app.types/Prefs)
                  (:ok prefs)
                    do
                      dispatch! $ Op :restore prefs
                      , true
                  (:err message)
                    do
                      println "|Ignored stored preferences; automatic saving is paused:" message
                      , false
              (:none) true
          :schema $ quote $ Fn (-> Bool) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.main $ :require
          respo.core :refer $ render! clear-cache!
          respo.ffi.browser :refer $ narrow-element
          app.comp.container :refer $ comp-container
          app.updater :as updater
          app.types :refer $ Op
          app.loader :refer $ restore-cached! check-resumable! load-from-query! sync-url-target!
          |../src/dom-helpers.mjs :refer $ reveal_panel listen_keys focus_later install_tooltips
          |../src/sunburst.mjs :refer $ install_sunburst
          app.config :as config
          js-ffi.browser :as browser
          js-ffi.contract :refer $ expect-string
          |./calcit.build-errors :default build-errors
          |bottom-tip :default hud!
          respo.memo :refer $ with-memo-frame
    'app.program $ %{} 'FileEntry
      :defs $ {}
        'RawEdn $ %{} 'CodeEntry
          :code $ quote $ defenum RawEdn (:nil) (:bool Bool) (:num Number) (:str String) (:tag String) (:sym String)
            :list $ List RawEdn
            :set $ List RawEdn
            :map $ Map String RawEdn
            :quote CirruNode
          :schema $ quote EnumDef
        'SearchHit $ %{} 'CodeEntry
          :code $ quote $ defstruct SearchHit (:score Number) (:id String)
          :schema $ quote StructDef
        'all-defs $ %{} 'CodeEntry (:doc "|Every definition of every namespace.")
          :code $ quote $ defn all-defs (namespaces)
            .flat-map (sorted-values namespaces)
              fn (ns-info)
                sorted-values $ :defs ns-info
          :schema $ quote $ Fn (Map String NsInfo)
            -> $ List DefInfo
        'at-most $ %{} 'CodeEntry
          :code $ quote $ defn at-most (hi x)
            if (> x hi) hi x
          :schema $ quote $ Fn Number Number (-> Number)
        'build-target-query $ %{} 'CodeEntry
          :doc "|Builds an updated ?repo=...&ns=...&def=... query string when the loaded file matches the active remote URL query."
          :code $ quote $ defn build-target-query (current-search file-name target-id)
            let
                query $ parse-url-query current-search
                matched $ match (:repo query)
                  (:some repo)
                    if (= repo file-name)
                      Some $ [] |repo repo
                      , None
                  (:none)
                    match (:url query)
                      (:some url)
                        if (= url file-name)
                          Some $ [] |url url
                          , None
                      (:none) None
              match matched
                (:none) None
                (:some pair)
                  let
                      param-key $ .unwrap-or (.get pair 0) |repo
                      spec $ .unwrap-or (.get pair 1) |
                      base $ str |? param-key |= $ encode-query-part spec
                    match target-id
                      (:none) (Some base)
                      (:some id)
                        let
                            parts $ split-id id
                            ns-name $ .unwrap-or (.get parts 0) |
                            def-name $ .unwrap-or (.get parts 1) |
                          cond
                              and
                                not $ .empty? ns-name
                                not $ .empty? def-name
                              Some $ str base |&ns= (encode-query-part ns-name) |&def= $ encode-query-part def-name
                            (not (.empty? ns-name))
                              Some $ str base |&ns= $ encode-query-part ns-name
                            true $ Some base
          :schema $ quote $ Fn String String (Option String)
            -> $ Option String
          :tests $ [] $ %{} 'TestEntry (:name |builds-synced-query-for-remote-only)
            :code $ quote $ do
              assert=
                Some |?repo=TopixIM/copyboard&ns=app.schema&def=parse-server-op
                build-target-query |?repo=TopixIM/copyboard |TopixIM/copyboard $ Some |app.schema/parse-server-op
              assert=
                Some |?repo=TopixIM/copyboard&ns=app.main&def=code-%3Etree
                build-target-query |?repo=TopixIM/copyboard&ns=app.old&def=x |TopixIM/copyboard $ Some |app.main/code->tree
              assert= (Some |?repo=TopixIM/copyboard) (build-target-query |?repo=TopixIM/copyboard&ns=app.schema&def=x |TopixIM/copyboard None)
              assert=
                Some |?url=https://example.com/calcit.cirru&ns=app.main&def=main!
                build-target-query |?url=https://example.com/calcit.cirru |https://example.com/calcit.cirru $ Some |app.main/main!
              assert= None $ build-target-query |?repo=TopixIM/copyboard |local.cirru $ Some |app.main/main!
              assert= None $ build-target-query | |local.cirru $ Some |app.main/main!
        'cirru-leaves $ %{} 'CodeEntry
          :doc "|All leaf texts in a Cirru tree, in reading order."
          :code $ quote $ defn cirru-leaves (tree)
            match tree
              (String text) ([] text)
              (List items) (.flat-map items cirru-leaves)
          :schema $ quote $ Fn CirruNode
            -> $ List String
        'code->tree $ %{} 'CodeEntry
          :doc "|Checked String/List tree for quoted Cirru source; public conversion preserves leaf roots, empty lists and original token text."
          :code $ quote $ defn code->tree (code) code
          :schema $ quote $ Fn CirruNode (-> CirruNode)
        'collect-users $ %{} 'CodeEntry
          :doc "|Reverse dependency index: definition id to the ids that reference it."
          :code $ quote $ defn collect-users (namespaces)
            foldl (all-defs namespaces) ({})
              fn (acc info)
                foldl (:deps info) acc $ fn (acc2 dep)
                  .assoc acc2 dep $ .concat
                    .unwrap-or (.get acc2 dep) ([])
                    [] $ :id info
          :schema $ quote $ Fn (Map String NsInfo)
            -> $ Map String $ List String
        'decode-edn-list $ %{} 'CodeEntry
          :code $ quote $ defn decode-edn-list (items)
            let
                init $ Result :ok $ []
              foldl items init $ fn (acc item)
                match acc
                  (:err msg) (Result :err msg)
                  (:ok out)
                    if (edn-comment? item) (Result :ok out)
                      match (decode-edn-node item)
                        (:err msg) (Result :err msg)
                        (:ok v)
                          Result :ok $ .append out v
          :schema $ quote $ Fn (List CirruNode)
            -> $ Result (List RawEdn) String
        'decode-edn-node $ %{} 'CodeEntry
          :code $ quote $ defn decode-edn-node (node)
            match node
              (String leaf)
                cond
                    = leaf |nil
                    Result :ok $ RawEdn :nil
                  (= leaf |true)
                    Result :ok $ RawEdn :bool true
                  (= leaf |false)
                    Result :ok $ RawEdn :bool false
                  (.starts-with? leaf ||)
                    Result :ok $ RawEdn :str $ .slice leaf 1
                  (.starts-with? leaf |:)
                    Result :ok $ RawEdn :tag $ .slice leaf 1
                  (.starts-with? leaf |')
                    Result :ok $ RawEdn :sym $ .slice leaf 1
                  true $ match (parse-float leaf)
                    (:ok n)
                      Result :ok $ RawEdn :num n
                    (:err _)
                      Result :err $ str "|Unknown Cirru EDN token: " leaf
              (List xs)
                match (.first xs)
                  (:none) (Result :err "|Unexpected empty Cirru EDN expression")
                  (:some head)
                    match head
                      (List _) (Result :err "|Expected Cirru EDN operator leaf")
                      (String op)
                        cond
                            = op |do
                            if
                              = (.len xs) 2
                              match (.get xs 1)
                                (:some arg) (decode-edn-node arg)
                                (:none) (Result :err "|do expects 1 argument")
                              Result :err "|do expects 1 argument"
                          (= op |quote)
                            if
                              = (.len xs) 2
                              match (.get xs 1)
                                (:some arg)
                                  Result :ok $ RawEdn :quote arg
                                (:none) (Result :err "|quote expects 1 argument")
                              Result :err "|quote expects 1 argument"
                          (= op |[])
                            match
                              decode-edn-list $ .slice xs 1
                              (:ok out)
                                Result :ok $ RawEdn :list out
                              (:err msg) (Result :err msg)
                          (= op |#{})
                            match
                              decode-edn-list $ .slice xs 1
                              (:ok out)
                                Result :ok $ RawEdn :set out
                              (:err msg) (Result :err msg)
                          (= op |{})
                            match
                              decode-edn-pairs $ .slice xs 1
                              (:ok out)
                                Result :ok $ RawEdn :map out
                              (:err msg) (Result :err msg)
                          (= op |%{})
                            if
                              >= (.len xs) 2
                              match
                                decode-edn-pairs $ .slice xs 2
                                (:ok out)
                                  Result :ok $ RawEdn :map out
                                (:err msg) (Result :err msg)
                              Result :err "|%{} expects record name"
                          (= op |::)
                            match
                              decode-edn-list $ .slice xs 1
                              (:ok out)
                                Result :ok $ RawEdn :list out
                              (:err msg) (Result :err msg)
                          (= op |buf)
                            Result :ok $ RawEdn :list $ []
                          true $ Result :err $ str "|Unknown Cirru EDN operator: " op
          :schema $ quote $ Fn CirruNode
            -> $ Result RawEdn String
        'decode-edn-pairs $ %{} 'CodeEntry
          :code $ quote $ defn decode-edn-pairs (items)
            let
                init $ Result :ok $ {}
              foldl items init $ fn (acc item)
                match acc
                  (:err msg) (Result :err msg)
                  (:ok out)
                    if (edn-comment? item) (Result :ok out)
                      match item
                        (String _) (Result :err "|Expected map entry pair")
                        (List pair)
                          if
                            = (.len pair) 2
                            match (.get pair 0)
                              (:none) (Result :err "|Expected 2-element map entry pair")
                              (:some k-node)
                                match (decode-edn-node k-node)
                                  (:err msg) (Result :err msg)
                                  (:ok k)
                                    match (.get pair 1)
                                      (:none) (Result :err "|Expected 2-element map entry pair")
                                      (:some v-node)
                                        match (decode-edn-node v-node)
                                          (:err msg) (Result :err msg)
                                          (:ok v)
                                            Result :ok $ .assoc out (edn-key-text k) v
                            Result :err "|Expected 2-element map entry pair"
          :schema $ quote $ Fn (List CirruNode)
            -> $ Result (Map String RawEdn) String
        'decode-query-part $ %{} 'CodeEntry
          :code $ quote $ defn decode-query-part (raw)
            let
                text $ &str:replace raw |+ "| "
                n $ .len text
              loop
                  i 0
                  out |
                if (>= i n) out $ let
                    ch $ .unwrap-or (.get text i) |
                  if
                    and (= ch |%)
                      < (+ i 2) n
                    let
                        h1 $ .and-then
                          .get text $ + i 1
                          , hex-digit
                        h2 $ .and-then
                          .get text $ + i 2
                          , hex-digit
                      match h1
                        (:some a)
                          match h2
                            (:some b)
                              let
                                  code $ + (* a 16) b
                                if (< code 128)
                                  recur (+ i 3)
                                    str out $ char-from-code code
                                  recur (inc i) (str out ch)
                            (:none)
                              recur (inc i) (str out ch)
                        (:none)
                          recur (inc i) (str out ch)
                    recur (inc i) (str out ch)
          :schema $ quote $ Fn String (-> String)
        'def-id $ %{} 'CodeEntry
          :doc "|Joins a namespace and a definition name into `ns/def`."
          :code $ quote $ defn def-id (ns def-name) (str ns |/ def-name)
          :schema $ quote $ Fn String String (-> String)
        'dynamic-ratio $ %{} 'CodeEntry
          :doc "|Share of recorded source types that still mention Dynamic, or -1 when nothing was recorded."
          :code $ quote $ defn dynamic-ratio (info)
            let
                types $ :types info
                total $ .len types
              if (= total 0) -1 $ /
                .len $ .filter-kv types $ fn (path t) (.includes? t |Dynamic)
                , total
          :schema $ quote $ Fn DefInfo (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |ratio-of-dynamic-types)
            :code $ quote $ let
                program $ parse-program sample-ir
                info $ .unwrap $ lookup-def program |app.main/double
              assert= 0.5 $ dynamic-ratio info
        'edn-comment? $ %{} 'CodeEntry
          :code $ quote $ defn edn-comment? (node)
            match node
              (String _) false
              (List xs)
                match (.first xs)
                  (:some head)
                    match head
                      (String s) (= s |;)
                      (List _) false
                  (:none) false
          :schema $ quote $ Fn CirruNode (-> Bool)
        'edn-key-text $ %{} 'CodeEntry
          :code $ quote $ defn edn-key-text (k)
            match k
              (:str s) s
              (:tag s) s
              (:sym s) s
              (:num n) (str n)
              (:bool b) (if b |true |false)
              (:nil) |nil
              _ $ raise "|Unsupported Cirru EDN map key"
          :schema $ quote $ Fn RawEdn (-> String)
        'edn-list $ %{} 'CodeEntry
          :code $ quote $ defn edn-list (raw)
            match raw
              (:list xs) xs
              (:set xs) xs
              _ $ []
          :schema $ quote $ Fn RawEdn
            -> $ List RawEdn
        'edn-map $ %{} 'CodeEntry
          :code $ quote $ defn edn-map (raw)
            match raw
              (:map m) m
              _ $ {}
          :schema $ quote $ Fn RawEdn
            -> $ Map String RawEdn
        'edn-name-text $ %{} 'CodeEntry
          :code $ quote $ defn edn-name-text (raw)
            match raw
              (:some v)
                match v
                  (:str s) s
                  (:tag s) s
                  (:sym s) s
                  _ |
              (:none) |
          :schema $ quote $ Fn (Option RawEdn) (-> String)
        'edn-origin $ %{} 'CodeEntry
          :code $ quote $ defn edn-origin (raw)
            match raw
              (:tag s)
                cond
                    = s |project
                    , :project
                  (= s |dep) :dep
                  (= s |core) :core
                  true :project
              _ :project
          :schema $ quote $ Fn RawEdn (-> Tag)
        'edn-quote $ %{} 'CodeEntry
          :code $ quote $ defn edn-quote (raw)
            match raw
              (:quote node) node
              _ $ raise "|Expected quoted Cirru node"
          :schema $ quote $ Fn RawEdn (-> CirruNode)
        'encode-query-part $ %{} 'CodeEntry
          :code $ quote $ defn encode-query-part (text)
            -> text (&str:replace |% |%25) (&str:replace |& |%26) (&str:replace |= |%3D) (&str:replace |# |%23) (&str:replace |+ |%2B) (&str:replace "| " |%20) (&str:replace |? |%3F) (&str:replace |> |%3E) (&str:replace |< |%3C)
              &str:replace (char-from-code 34) |%22
          :schema $ quote $ Fn String (-> String)
        'first-leaf $ %{} 'CodeEntry
          :doc "|The leading leaf text of a list tree, empty otherwise."
          :code $ quote $ defn first-leaf (tree)
            match tree
              (String _) |
              (List items)
                match (.first items)
                  (:some head)
                    match head
                      (String text) text
                      (List _) |
                  (:none) |
          :schema $ quote $ Fn CirruNode (-> String)
        'fuzzy-score $ %{} 'CodeEntry
          :doc "|-1 when `query` is not a subsequence of `id`; higher is a better match."
          :code $ quote $ defn fuzzy-score (query id name)
            if (.empty? query) 0 $ let
                lower-id $ lower-ascii id
                lower-q $ lower-ascii query
                found? $ subsequence? lower-q lower-id
              if (not found?) -1 $ + 10
                if
                  .starts-with? (lower-ascii name) lower-q
                  , 100 0
                if
                  .includes? (lower-ascii name) lower-q
                  , 50 0
                if (.includes? lower-id lower-q) 20 0
                negate $ at-most 9 $ * 0.05 (.len id)
          :schema $ quote $ Fn String String String (-> Number)
        'hex-digit $ %{} 'CodeEntry
          :code $ quote $ defn hex-digit (ch)
            let
                code $ get-char-code ch
              cond
                  and (>= code 48) (<= code 57)
                  Some $ - code 48
                (and (>= code 65) (<= code 70))
                  Some $ - code 55
                (and (>= code 97) (<= code 102))
                  Some $ - code 87
                true None
          :schema $ quote $ Fn String
            -> $ Option Number
        'lookup-def $ %{} 'CodeEntry (:doc "|Finds a definition by `ns/def` id.")
          :code $ quote $ defn lookup-def (program id)
            let
                parts $ split-id id
              -> (:namespaces program)
                .get $ .unwrap-or (.get parts 0) |
                .and-then $ fn (ns-info)
                  .get (:defs ns-info)
                    .unwrap-or (.get parts 1) |
          :schema $ quote $ Fn Program String
            -> $ Option DefInfo
        'lower-ascii $ %{} 'CodeEntry
          :doc "|ASCII lower case; Calcit strings have no case conversion method."
          :code $ quote $ defn lower-ascii (text)
            foldl (range 65 91) text $ fn (acc code)
              &str:replace acc (char-from-code code)
                char-from-code $ + code 32
          :schema $ quote $ Fn String (-> String)
        'normalize-remote-urls $ %{} 'CodeEntry
          :doc "|Normalizes owner/repo, owner/repo@ref, GitHub URLs, or raw URLs into candidate raw fetch URLs."
          :code $ quote $ defn normalize-remote-urls (raw)
            let
                trimmed $ .trim raw
              cond
                  .empty? trimmed
                  Result :err "|Enter a GitHub repo (owner/repo) or a raw URL."
                (or (.starts-with? trimmed |https://github.com/) (.starts-with? trimmed |http://github.com/))
                  let
                      prefix-len $ if (.starts-with? trimmed |https://github.com/) 19 18
                      cleaned $ strip-query-hash $ .slice trimmed prefix-len None
                      segs $ .filter (.split cleaned |/)
                        fn (s)
                          not $ .empty? s
                    if
                      < (.len segs) 2
                      Result :err "|Expected a GitHub repository URL with owner and repo."
                      let
                          owner $ .unwrap-or (.get segs 0) |
                          repo $ strip-suffix
                            .unwrap-or (.get segs 1) |
                            , |.git
                          base $ str |https://raw.githubusercontent.com/ owner |/ repo |/
                          kind $ .unwrap-or (.get segs 2) |
                        cond
                            = (.len segs) 2
                            Result :ok $ [] (str base |main/calcit.cirru) (str base |master/calcit.cirru)
                          (and (= kind |tree) (>= (.len segs) 4))
                            let
                                tail $ .join-string (.slice segs 3 None) |/
                                path $ if (.ends-with? tail |.cirru) tail $ str tail |/calcit.cirru
                              Result :ok $ [] $ str base path
                          (and (= kind |blob) (>= (.len segs) 5))
                            let
                                tail $ .join-string (.slice segs 3 None) |/
                              Result :ok $ [] $ str base tail
                          true $ Result :err "|Unsupported GitHub URL; use a repo, tree, blob, or raw URL."
                (or (.starts-with? trimmed |https://) (.starts-with? trimmed |http://))
                  Result :ok $ [] trimmed
                true $ let
                    segs $ .split trimmed |/
                  if
                    or
                      not= (.len segs) 2
                      .includes? trimmed "| "
                    Result :err "|Expected owner/repo, owner/repo@ref, or an https:// URL."
                    let
                        owner $ .unwrap-or (.get segs 0) |
                        repo-part $ .unwrap-or (.get segs 1) |
                      if
                        or (.empty? owner) (.empty? repo-part)
                        Result :err "|Expected owner/repo, owner/repo@ref, or an https:// URL."
                        match (.find-index repo-part |@)
                          (:some idx)
                            let
                                repo $ strip-suffix
                                  .slice repo-part 0 $ Some idx
                                  , |.git
                                git-ref $ .slice repo-part (inc idx) None
                              if
                                or (.empty? repo) (.empty? git-ref)
                                Result :err "|Expected owner/repo@ref with a non-empty ref."
                                Result :ok $ [] $ str |https://raw.githubusercontent.com/ owner |/ repo |/ git-ref |/calcit.cirru
                          (:none)
                            let
                                repo $ strip-suffix repo-part |.git
                              if (.empty? repo) (Result :err "|Expected owner/repo with a non-empty repo name.")
                                Result :ok $ [] (str |https://raw.githubusercontent.com/ owner |/ repo |/main/calcit.cirru) (str |https://raw.githubusercontent.com/ owner |/ repo |/master/calcit.cirru)
          :schema $ quote $ Fn String
            -> $ Result (List String) String
          :tests $ []
            %{} 'TestEntry (:name |shorthand-default-branches)
              :code $ quote $ assert= (normalize-remote-urls |calcit-lang/calcit-viewer)
                Result :ok $ [] |https://raw.githubusercontent.com/calcit-lang/calcit-viewer/main/calcit.cirru |https://raw.githubusercontent.com/calcit-lang/calcit-viewer/master/calcit.cirru
            %{} 'TestEntry (:name |shorthand-with-ref)
              :code $ quote $ assert= (normalize-remote-urls |Respo/respo.calcit@0.20.21)
                Result :ok $ [] |https://raw.githubusercontent.com/Respo/respo.calcit/0.20.21/calcit.cirru
            %{} 'TestEntry (:name |github-repo-tree-blob-urls)
              :code $ quote $ do
                assert= (normalize-remote-urls |https://github.com/calcit-lang/calcit-viewer/)
                  Result :ok $ [] |https://raw.githubusercontent.com/calcit-lang/calcit-viewer/main/calcit.cirru |https://raw.githubusercontent.com/calcit-lang/calcit-viewer/master/calcit.cirru
                assert=
                  normalize-remote-urls |https://github.com/Respo/respo.calcit/tree/0.20.21
                  Result :ok $ [] |https://raw.githubusercontent.com/Respo/respo.calcit/0.20.21/calcit.cirru
                assert=
                  normalize-remote-urls |https://github.com/calcit-lang/calcit-viewer/blob/main/scripts/fixtures/contract-app.cirru
                  Result :ok $ [] |https://raw.githubusercontent.com/calcit-lang/calcit-viewer/main/scripts/fixtures/contract-app.cirru
            %{} 'TestEntry (:name |direct-raw-and-invalid)
              :code $ quote $ do
                assert=
                  normalize-remote-urls |https://raw.githubusercontent.com/calcit-lang/calcit-viewer/main/calcit.cirru
                  Result :ok $ [] |https://raw.githubusercontent.com/calcit-lang/calcit-viewer/main/calcit.cirru
                assert=
                  match (normalize-remote-urls "|  ")
                    (:err _) true
                    (:ok _) false
                  , true
                assert=
                  match (normalize-remote-urls |not-a-repo)
                    (:err _) true
                    (:ok _) false
                  , true
        'ns-imports $ %{} 'CodeEntry
          :doc "|Reads `:require` rules of an `ns` form into referred names and namespace aliases."
          :code $ quote $ defn ns-imports (ns-tree)
            let
                forms $ match ns-tree
                  (String _) ([])
                  (List items) items
                require-form $ .find forms $ fn (form)
                  match form
                    (String _) false
                    (List _)
                      = (first-leaf form) |:require
                rules $ match require-form
                  (:some form)
                    match form
                      (String _) ([])
                      (List items) (.rest items)
                  (:none) ([])
              foldl rules
                {}
                  :refers $ {}
                  :aliases $ {}
                fn (acc rule)
                  match rule
                    (String _) acc
                    (List _)
                      let
                          items $ .filter (cirru-leaves rule)
                            fn (x) (not= x |[])
                          target $ .strip-prefix
                            .unwrap-or (.first items) |
                            , |\|
                          kind $ .unwrap-or (.get items 1) |
                        cond
                            = kind |:as
                            update-section acc :aliases
                              .unwrap-or (.get items 2) |
                              , target
                          (= kind |:refer)
                            foldl (.slice items 2 None) acc $ fn (acc2 name)
                              update-section acc2 :refers name $ def-id target name
                          true acc
          :schema $ quote $ Fn CirruNode
            -> $ Map Tag $ Map String String
          :tests $ [] $ %{} 'TestEntry (:name |reads-refer-and-as)
            :code $ quote $ let
                imports $ ns-imports $ [] |ns |app.main
                  [] |:require ([] |respo.core |:refer |div |span) ([] |app.config |:as |config)
              assert= (Some |respo.core/span)
                .get
                  .unwrap $ .get imports :refers
                  , |span
              assert= (Some |app.config)
                .get
                  .unwrap $ .get imports :aliases
                  , |config
        'parse-edn $ %{} 'CodeEntry
          :code $ quote $ defn parse-edn (text)
            match (try-parse-edn text)
              (:ok v) v
              (:err msg) (raise msg)
          :schema $ quote $ Fn String (-> RawEdn)
        'parse-entries $ %{} 'CodeEntry
          :doc "|Program entries from a Snapshot `:entries` map or IR `:meta :entries`, `default` first."
          :code $ quote $ defn parse-entries (raw)
            match raw
              (:none) ([])
              (:some v)
                let
                    entries $ map-list-kv (edn-map v)
                      fn (name config)
                        EntryInfo :name name :init-fn
                          edn-name-text $ read-field config :init-fn
                          , :reload-fn
                            edn-name-text $ read-field config :reload-fn
                            , :description $ read-string config :description
                  .sort entries $ fn (a b)
                    cond
                        = (:name a) |default
                        , -1
                      (= (:name b) |default)
                        , 1
                      true $ .compare (:name a) (:name b)
          :schema $ quote $ Fn (Option RawEdn)
            -> $ List EntryInfo
          :tests $ []
            %{} 'TestEntry (:name |entries-default-first)
              :code $ quote $ let
                  entries $ parse-entries $ Some
                    parse-edn "|{} (:test $ {} (:init-fn 'app.test/run!) (:reload-fn 'app.test/run!)) (:default $ {} (:init-fn 'app.main/main!) (:reload-fn 'app.main/reload!) (:description |App))"
                assert= ([] |default |test)
                  .map entries $ fn (e) (:name e)
                assert= |app.main/main! $ :init-fn $ .unwrap (.first entries)
                assert= |App $ :description $ .unwrap (.first entries)
            %{} 'TestEntry (:name |string-and-tag-entry-keys)
              :code $ quote $ let
                  entries $ parse-entries $ Some
                    parse-edn "|{} (|main $ {} (:init-fn |app.main/main!)) (:test $ {} (:init-fn |app.test/main!))"
                  names $ .map entries $ fn (e) (:name e)
                assert= ([] |main |test) names
              :tags $ #{} :unit
        'parse-ir $ %{} 'CodeEntry
          :doc "|Reads `program-ir.cirru` written by `calcit ir` (`:sources` section)."
          :code $ quote $ defn parse-ir (data)
            let
                empty-map $ RawEdn :map $ {}
                meta $ .unwrap-or (read-field data :meta) empty-map
                configs $ .unwrap-or (read-field data :configs) empty-map
                sources $ edn-map $ require-field data :sources
                namespaces $ .filter-map-kv sources $ fn (ns-name file)
                  let
                      defs $ edn-map $ require-field file :defs
                    MapEntryDecision :keep ns-name $ NsInfo :name ns-name :origin
                      edn-origin $ require-field file :origin
                      , :doc (read-string file :ns-doc) :code
                        edn-quote $ require-field file :ns-code
                        , :defs $ .filter-map-kv defs
                          fn (def-name d)
                            MapEntryDecision :keep def-name $ parse-ir-def ns-name def-name d
              Program :package (read-string meta :package) :calcit-version (read-string meta :calcit-version) :format :ir :init-fn (read-string configs :init-fn) :namespaces namespaces :users (collect-users namespaces) :entries $ match (read-field meta :entries)
                (:some listed)
                  parse-entries $ Some listed
                (:none)
                  [] $ EntryInfo :name |default :init-fn
                    edn-name-text $ read-field configs :init-fn
                    , :reload-fn
                      edn-name-text $ read-field configs :reload-fn
                      , :description |
          :schema $ quote $ Fn RawEdn (-> Program)
          :tests $ [] $ %{} 'TestEntry (:name |reads-sources)
            :code $ quote $ let
                program $ parse-program sample-ir
                info $ .unwrap $ lookup-def program |app.main/main!
              assert= :ir $ :format program
              assert= |app.main/main! $ :init-fn program
              assert= ([] |app.main/double) (:deps info)
              assert= (Some "|Fn $ -> Number") (:schema info)
              assert= ([] |app.main/main!)
                .unwrap $ get (:users program) |app.main/double
              assert= |Number $ .unwrap $ get (:types info) |3
        'parse-ir-def $ %{} 'CodeEntry (:doc "|One definition entry of `:sources`.")
          :code $ quote $ defn parse-ir-def (ns-name def-name d)
            let
                source $ edn-quote $ require-field d :source
                deps $ .map
                  edn-list $ .unwrap-or (read-field d :deps)
                    RawEdn :list $ []
                  fn (item)
                    edn-name-text $ Some item
                type-pairs $ edn-list $ .unwrap-or (read-field d :types)
                  RawEdn :list $ []
                init-types $ {}
                types $ foldl type-pairs init-types $ fn (acc item)
                  let
                      pair $ edn-list item
                    .assoc acc
                      edn-name-text $ .get pair 0
                      edn-name-text $ .get pair 1
              DefInfo :id (def-id ns-name def-name) :ns ns-name :name def-name :doc (read-string d :doc) :head (read-string d :head) :kind
                edn-name-text $ read-field d :kind
                , :source source :schema (read-option-string d :schema) :type (read-option-string d :type) :deps deps :calls (read-string-list d :calls) :callers (read-string-list d :callers) :referenced-by (read-string-list d :referenced-by) :types types :hash (read-string d :hash) :error (read-option-string d :error) :size (source-size source) :tests
                  parse-tests $ read-field d :tests
                  , :layer (read-option-string d :layer) :features (read-string-list d :features) :traits (read-string-list d :traits) :implementors (read-string-list d :implementors) :shape $ parse-shape $ read-field d :shape
          :schema $ quote $ Fn String String RawEdn (-> DefInfo)
          :tests $ []
            %{} 'TestEntry (:name |typed-core-metadata)
              :code $ quote $ let
                  raw $ parse-edn "|{} (:doc |Demo) (:head |defstruct) (:kind :struct) (:layer :static-core) (:features $ [] :io :state) (:traits $ [] |calcit.core/Show) (:implementors $ [] |app.main/Point) (:shape $ {} (:kind :struct) (:fields $ [] ([] :x |Number))) (:source $ quote $ defstruct Point $ :x Number)"
                  info $ parse-ir-def |app.main |Point raw
                assert= (:layer info) (Some |static-core)
                assert= (:features info) ([] |io |state)
                assert= (:traits info) ([] |calcit.core/Show)
                assert= (:implementors info) ([] |app.main/Point)
                assert= (:shape info)
                  Some $ ShapeInfo :kind |struct :items $ [] (ShapeItem :name |:x :detail |Number)
            %{} 'TestEntry (:name |call-graph-and-reverse-refs)
              :code $ quote $ let
                  raw $ parse-edn "|{} (:head |defn) (:kind :fn) (:deps $ [] |app.main/helper |app.main/Config) (:calls $ [] |app.main/helper) (:callers $ [] |app.main/main!) (:referenced-by $ [] |app.main/main! |app.main/bench!) (:source $ quote $ defn run () (helper))"
                  info $ parse-ir-def |app.main |run raw
                  legacy $ parse-ir-def |app.main |legacy $ parse-edn "|{} (:head |defn) (:kind :fn) (:deps $ [] |app.main/helper) (:source $ quote $ defn legacy () (helper))"
                assert= (:calls info) ([] |app.main/helper)
                assert= (:callers info) ([] |app.main/main!)
                assert= (:referenced-by info) ([] |app.main/main! |app.main/bench!)
                assert= (:calls legacy) ([])
                assert= (:callers legacy) ([])
                assert= (:referenced-by legacy) ([])
        'parse-program $ %{} 'CodeEntry
          :doc "|Reads either a `calcit ir` artifact or a `calcit.cirru` Snapshot."
          :code $ quote $ defn parse-program (text)
            match (try-parse-program text)
              (:ok p) p
              (:err msg) (raise msg)
          :schema $ quote $ Fn String (-> Program)
        'parse-shape $ %{} 'CodeEntry
          :doc "|Parses optional :shape metadata for structs, enums, unions, and traits."
          :code $ quote $ defn parse-shape (raw)
            match raw
              (:none) None
              (:some v)
                match v
                  (:map m)
                    let
                        explicit-kind $ read-option-string v :kind
                        from-key $ fn (field default-kind)
                          fn-type $ Fn Tag String $ -> (Option ShapeInfo)
                          match (read-field v field)
                            (:some sub)
                              let
                                  items $ parse-shape-items sub
                                if (.empty? items) None $ Some $ ShapeInfo :kind (.unwrap-or explicit-kind default-kind) :items items
                            (:none) None
                      match (from-key :fields |struct)
                        (:some info) (Some info)
                        (:none)
                          match (from-key :variants |enum)
                            (:some info) (Some info)
                            (:none)
                              match (from-key :members |union)
                                (:some info) (Some info)
                                (:none)
                                  match (from-key :methods |trait)
                                    (:some info) (Some info)
                                    (:none)
                                      let
                                          ks $ .sort
                                            .filter
                                              .to-list $ .keys m
                                              fn (k) (not= k |kind)
                                            fn (a b) (&compare a b)
                                          items $ .flat-map ks $ fn (k)
                                            match (.get m k)
                                              (:some entry)
                                                [] $ ShapeItem :name k :detail $ raw-edn-text entry
                                              (:none) ([])
                                        if
                                          and (.empty? items) (.none? explicit-kind)
                                          , None $ Some $ ShapeInfo :kind (.unwrap-or explicit-kind |shape) :items items
                  (:list xs)
                    let
                        items $ parse-shape-items v
                      if (.empty? items) None $ Some $ ShapeInfo :kind |shape :items items
                  (:quote node)
                    Some $ ShapeInfo :kind |shape :items $ []
                      ShapeItem :name (quote-text node) :detail |
                  (:str s)
                    if (.empty? s) None $ Some $ ShapeInfo :kind |shape :items
                      [] $ ShapeItem :name s :detail |
                  (:tag s)
                    if (.empty? s) None $ Some $ ShapeInfo :kind |shape :items
                      [] $ ShapeItem :name s :detail |
                  (:sym s)
                    if (.empty? s) None $ Some $ ShapeInfo :kind |shape :items
                      [] $ ShapeItem :name s :detail |
                  _ None
          :schema $ quote $ Fn (Option RawEdn)
            -> $ Option ShapeInfo
          :tests $ [] $ %{} 'TestEntry (:name |struct-enum-trait-shapes)
            :code $ quote $ do
              assert=
                parse-shape $ Some $ parse-edn "|{} (:kind :struct) (:fields $ [] ([] :x |Number) ([] :y |Number))"
                Some $ ShapeInfo :kind |struct :items $ [] (ShapeItem :name |:x :detail |Number) (ShapeItem :name |:y :detail |Number)
              assert=
                parse-shape $ Some $ parse-edn "|{} (:variants $ [] ({} (:name :ok) (:payload |T)) ({} (:name :err) (:payload |E)))"
                Some $ ShapeInfo :kind |enum :items $ [] (ShapeItem :name |ok :detail |T) (ShapeItem :name |err :detail |E)
              assert=
                parse-shape $ Some $ parse-edn "|{} (:methods $ {} (|.show |Fn))"
                Some $ ShapeInfo :kind |trait :items $ [] (ShapeItem :name |.show :detail |Fn)
              assert= (parse-shape None) None
        'parse-shape-item $ %{} 'CodeEntry
          :code $ quote $ defn parse-shape-item (item)
            match item
              (:list xs)
                let
                    name $ match (.get xs 0)
                      (:some first) (raw-edn-text first)
                      (:none) |
                    detail $ if
                      > (.len xs) 1
                      .join-string
                        .map (.slice xs 1 None) raw-edn-text
                        , "|, "
                      , |
                  ShapeItem :name name :detail detail
              (:map _)
                let
                    name $ let
                        n1 $ read-string item :name
                      if
                        not $ .empty? n1
                        , n1 $ let
                            n2 $ read-string item :tag
                          if
                            not $ .empty? n2
                            , n2 $ let
                                n3 $ read-string item :field
                              if
                                not $ .empty? n3
                                , n3 $ read-string item :method
                    detail $ match (read-field item :type)
                      (:some v) (raw-edn-text v)
                      (:none)
                        match (read-field item :signature)
                          (:some v) (raw-edn-text v)
                          (:none)
                            match (read-field item :schema)
                              (:some v) (raw-edn-text v)
                              (:none)
                                match (read-field item :payload)
                                  (:some v) (raw-edn-text v)
                                  (:none)
                                    match (read-field item :types)
                                      (:some v) (raw-edn-text v)
                                      (:none) |
                  ShapeItem :name name :detail detail
              _ $ ShapeItem :name (raw-edn-text item) :detail |
          :schema $ quote $ Fn RawEdn (-> ShapeItem)
        'parse-shape-items $ %{} 'CodeEntry
          :code $ quote $ defn parse-shape-items (value)
            match value
              (:list xs)
                .filter (.map xs parse-shape-item)
                  fn (item)
                    not $ .empty? $ :name item
              (:set xs)
                .filter (.map xs parse-shape-item)
                  fn (item)
                    not $ .empty? $ :name item
              (:map m)
                let
                    ks $ .sort
                      .to-list $ .keys m
                      fn (a b) (&compare a b)
                  .flat-map ks $ fn (k)
                    match (.get m k)
                      (:some v)
                        [] $ ShapeItem :name k :detail $ raw-edn-text v
                      (:none) ([])
              _ $ []
          :schema $ quote $ Fn RawEdn
            -> $ List ShapeItem
        'parse-snapshot $ %{} 'CodeEntry
          :doc "|Reads a `calcit.cirru` Snapshot. Types are only the declared schemas; dependencies are resolved from symbols."
          :code $ quote $ defn parse-snapshot (data)
            let
                empty-map $ RawEdn :map $ {}
                files $ edn-map $ require-field data :files
                entries-map $ .unwrap-or (read-field data :entries) empty-map
                default-entry $ .unwrap-or (read-field entries-map :default) empty-map
                raw-init $ read-field default-entry :init-fn
                bare $ .filter-map-kv files $ fn (ns-name file)
                  MapEntryDecision :keep ns-name $ parse-snapshot-ns ns-name file
                namespaces $ .filter-map-kv bare $ fn (ns-name ns-info)
                  MapEntryDecision :keep ns-name $ assoc ns-info :defs $ .filter-map-kv (:defs ns-info)
                    fn (def-name info)
                      MapEntryDecision :keep def-name $ assoc info :deps $ source-deps bare ns-info info
              Program :package (read-string data :package) :calcit-version | :format :snapshot :init-fn (edn-name-text raw-init) :namespaces namespaces :users (collect-users namespaces) :entries $ parse-entries $ read-field data :entries
          :schema $ quote $ Fn RawEdn (-> Program)
          :tests $ [] $ %{} 'TestEntry (:name |reads-snapshot)
            :code $ quote $ let
                program $ parse-program sample-snapshot
                main $ .unwrap $ lookup-def program |app.main/main!
              assert= :snapshot $ :format program
              assert= ([] |app.main/double) (:deps main)
              assert= (Some "|Fn $ -> Number") (:schema main)
              assert= |defn $ :head main
        'parse-snapshot-def $ %{} 'CodeEntry
          :doc "|One `CodeEntry` of a Snapshot, before dependencies are resolved."
          :code $ quote $ defn parse-snapshot-def (ns-name def-name entry)
            let
                code $ edn-quote $ require-field entry :code
                schema $ read-field entry :schema
              DefInfo :id (def-id ns-name def-name) :ns ns-name :name def-name :doc (read-string entry :doc) :head (first-leaf code) :kind | :source code :schema
                match schema
                  (:some raw)
                    Some $ quote-text $ edn-quote raw
                  (:none) None
                , :type None :deps ([]) :calls ([]) :callers ([]) :referenced-by ([]) :types ({}) :hash | :error None :size (source-size code) :tests
                  parse-tests $ read-field entry :tests
                  , :layer None :features ([]) :traits ([]) :implementors ([]) :shape None
          :schema $ quote $ Fn String String RawEdn (-> DefInfo)
        'parse-snapshot-ns $ %{} 'CodeEntry (:doc "|One `FileEntry` of a Snapshot.")
          :code $ quote $ defn parse-snapshot-ns (ns-name file)
            let
                ns-entry $ require-field file :ns
                defs $ edn-map $ require-field file :defs
              NsInfo :name ns-name :origin :project :doc (read-string ns-entry :doc) :code
                edn-quote $ require-field ns-entry :code
                , :defs $ .filter-map-kv defs $ fn (def-name entry)
                  MapEntryDecision :keep def-name $ parse-snapshot-def ns-name def-name entry
          :schema $ quote $ Fn String RawEdn (-> NsInfo)
        'parse-tests $ %{} 'CodeEntry
          :doc "|Definition tests from IR `:tests` maps or Snapshot `TestEntry` records."
          :code $ quote $ defn parse-tests (raw)
            match raw
              (:none) ([])
              (:some v)
                match v
                  (:list xs)
                    .map xs $ fn (item)
                      TestInfo :name (read-string item :name) :source $ edn-quote $ require-field item :code
                  _ $ raise "|Expected tests as a List"
          :schema $ quote $ Fn (Option RawEdn)
            -> $ List TestInfo
          :tests $ [] $ %{} 'TestEntry (:name |reads-ir-and-snapshot-tests)
            :code $ quote $ do
              assert= ([] |doubles)
                .map
                  parse-tests $ Some $ parse-edn "|[] $ {} (:name |doubles) (:code $ quote $ assert= 4 $ double 2)"
                  fn (t) (:name t)
              assert= ([] |rec)
                .map
                  parse-tests $ Some $ parse-edn "|[] $ %{} 'TestEntry (:name |rec) (:code $ quote $ do 1)"
                  fn (t) (:name t)
              assert= ([]) (parse-tests None)
        'parse-url-query $ %{} 'CodeEntry
          :doc "|Parses ?repo=, ?url=, ?ns=, and ?def= parameters from a URL search string."
          :code $ quote $ defn parse-url-query (search)
            let
                trimmed $ .trim search
                body $ if (.starts-with? trimmed |?) (.slice trimmed 1 None) trimmed
                init $ UrlQuery :repo None :url None :ns None :def None
              if (.empty? body) init $ foldl (.split body |&) init $ fn (acc seg)
                if (.empty? seg) acc $ let
                    eq-idx $ .find-index seg |=
                    key-raw $ match eq-idx
                      (:some idx)
                        .slice seg 0 $ Some idx
                      (:none) seg
                    val-raw $ match eq-idx
                      (:some idx)
                        .slice seg (inc idx) None
                      (:none) |
                    key $ .trim $ decode-query-part key-raw
                    val $ .trim $ decode-query-part val-raw
                  if (.empty? val) acc $ cond
                      and (= key |repo)
                        .none? $ :repo acc
                      assoc acc :repo $ Some val
                    (and (= key |url) (.none? (:url acc)))
                      assoc acc :url $ Some val
                    (and (= key |ns) (.none? (:ns acc)))
                      assoc acc :ns $ Some val
                    (and (= key |def) (.none? (:def acc)))
                      assoc acc :def $ Some val
                    true acc
          :schema $ quote $ Fn String (-> UrlQuery)
          :tests $ [] $ %{} 'TestEntry (:name |parses-repo-url-ns-and-def)
            :code $ quote $ let
                empty-q $ parse-url-query |
                full $ parse-url-query |?repo=TopixIM/copyboard&ns=app.schema&def=parse-server-op
                ns-only $ parse-url-query |?repo=TopixIM/copyboard&ns=app.schema
                encoded $ parse-url-query |?url=https://example.com/calcit.cirru&ns=app.main&def=code-%3Etree
                blanks $ parse-url-query |?repo=TopixIM%2Fcopyboard&ns=&def=%20%20&extra=1
                both $ parse-url-query |?url=https://a.test/calcit.cirru&repo=org/app
              assert= None $ :repo empty-q
              assert= None $ :ns empty-q
              assert= None $ :def empty-q
              assert= None $ url-query-spec empty-q
              assert= (Some |TopixIM/copyboard) (:repo full)
              assert= (Some |app.schema) (:ns full)
              assert= (Some |parse-server-op) (:def full)
              assert= (Some |TopixIM/copyboard) (url-query-spec full)
              assert= (Some |app.schema) (:ns ns-only)
              assert= None $ :def ns-only
              assert= (Some |https://example.com/calcit.cirru) (url-query-spec encoded)
              assert= (Some |code->tree) (:def encoded)
              assert= (Some |TopixIM/copyboard) (:repo blanks)
              assert= None $ :ns blanks
              assert= None $ :def blanks
              assert= (Some |org/app) (url-query-spec both)
              assert= |bad%ZZ $ decode-query-part |bad%ZZ
        'quote-text $ %{} 'CodeEntry
          :doc "|One-line text of a quoted Cirru expression such as a schema."
          :code $ quote $ defn quote-text (code)
            match code
              (String leaf) leaf
              (List _)
                .trim $ format-cirru $ [] code
          :schema $ quote $ Fn CirruNode (-> String)
        'raw-edn-text $ %{} 'CodeEntry
          :doc "|Formats a RawEdn value as concise inline text for shape metadata."
          :code $ quote $ defn raw-edn-text (value)
            match value
              (:str s) s
              (:tag s) (str |: s)
              (:sym s) s
              (:num n) (str n)
              (:bool b) (if b |true |false)
              (:nil) |nil
              (:quote node) (quote-text node)
              (:list xs)
                .join-string (.map xs raw-edn-text) "|, "
              (:set xs)
                .join-string (.map xs raw-edn-text) "|, "
              (:map _) |{...}
          :schema $ quote $ Fn RawEdn (-> String)
        'read-field $ %{} 'CodeEntry
          :doc "|Reads a field of a Snapshot record or a plain map; nil when missing."
          :code $ quote $ defn read-field (value field)
            match value
              (:map m)
                match
                  .get m $ .to-string field
                  (:some v)
                    match v
                      (:nil) None
                      _ $ Some v
                  (:none) None
              _ None
          :schema $ quote $ Fn RawEdn Tag
            -> $ Option RawEdn
          :tests $ [] $ %{} 'TestEntry (:name |typed-map-and-record-inputs)
            :code $ quote $ let
                fields $ parse-edn "|{} (:name |map) (:description |Example)"
                entry $ parse-edn "|%{} 'EntryInfo (:name |record) (:init-fn |app.main/main!) (:reload-fn |app.main/reload!) (:description |Example)"
                entries $ Some $ parse-edn "|{} (:default $ {} (:name |map) (:description |Example))"
                source $ edn-quote $ parse-edn "|quote $ do 1"
                test-data $ parse-edn "|[] $ {} (:code $ quote $ do 1)"
              assert=
                Some $ RawEdn :str |map
                read-field fields :name
              assert= (Some |record) (read-option-string entry :name)
              assert= |Example $ read-string entry :description
              assert= |Example $ :description $ .unwrap
                .first $ parse-entries entries
              assert= source $ :source $ .unwrap
                .first $ parse-tests $ Some test-data
        'read-option-string $ %{} 'CodeEntry (:doc "|Reads an optional string field.")
          :code $ quote $ defn read-option-string (value field)
            match (read-field value field)
              (:some v)
                match v
                  (:str s) (Some s)
                  (:tag s) (Some s)
                  (:sym s) (Some s)
                  _ None
              (:none) None
          :schema $ quote $ Fn RawEdn Tag
            -> $ Option String
        'read-string $ %{} 'CodeEntry (:doc "|Reads a string field, empty when missing.")
          :code $ quote $ defn read-string (value field)
            .unwrap-or (read-option-string value field) |
          :schema $ quote $ Fn RawEdn Tag (-> String)
        'read-string-list $ %{} 'CodeEntry
          :doc "|Reads an optional list or set of strings/tags/symbols, defaulting to empty."
          :code $ quote $ defn read-string-list (value field)
            match (read-field value field)
              (:some v)
                let
                    items $ match v
                      (:list xs) xs
                      (:set xs) xs
                      _ $ []
                  .filter
                    .map items $ fn (item)
                      edn-name-text $ Some item
                    fn (s)
                      not $ .empty? s
              (:none) ([])
          :schema $ quote $ Fn RawEdn Tag
            -> $ List String
        'require-field $ %{} 'CodeEntry
          :code $ quote $ defn require-field (raw field)
            match (read-field raw field)
              (:some v) v
              (:none)
                raise $ str "|Missing required field: " field
          :schema $ quote $ Fn RawEdn Tag (-> RawEdn)
        'resolve-leaf $ %{} 'CodeEntry
          :doc "|Resolves a symbol leaf inside `ns-info` to a definition id: qualified names, `:as` aliases, `:refer` names, same-namespace definitions, then calcit.core."
          :code $ quote $ defn resolve-leaf (namespaces ns-info leaf)
            resolve-with namespaces
              ns-imports $ code->tree $ :code ns-info
              , ns-info leaf
          :schema $ quote $ Fn (Map String NsInfo) NsInfo String
            -> $ Option String
          :tests $ [] $ %{} 'TestEntry (:name |resolves-local-and-imported)
            :code $ quote $ let
                program $ parse-program sample-snapshot
                namespaces $ :namespaces program
                main-ns $ .unwrap $ get namespaces |app.main
              assert= (Some |app.main/double) (resolve-leaf namespaces main-ns |double)
              assert= None $ resolve-leaf namespaces main-ns |unknown
        'resolve-query-target $ %{} 'CodeEntry
          :doc "|Resolves optional requested ns/def against a loaded Program, falling back within the namespace or to None."
          :code $ quote $ defn resolve-query-target (program target-ns target-def)
            match target-ns
              (:some ns-name)
                match
                  .get (:namespaces program) ns-name
                  (:none) None
                  (:some ns-info)
                    let
                        exact $ .and-then target-def $ fn (def-name)
                          .map
                            .get (:defs ns-info) def-name
                            fn (info) (:id info)
                      match exact
                        (:some id) (Some id)
                        (:none)
                          let
                              init-id $ :init-fn program
                              init-parts $ split-id init-id
                              init-ns $ .unwrap-or (.get init-parts 0) |
                            if
                              and (= init-ns ns-name)
                                .some? $ lookup-def program init-id
                              Some init-id
                              .map
                                .first $ sorted-values $ :defs ns-info
                                fn (info) (:id info)
              (:none)
                .and-then target-def $ fn (def-name)
                  .map (lookup-def program def-name)
                    fn (info) (:id info)
          :schema $ quote $ Fn Program (Option String) (Option String)
            -> $ Option String
          :tests $ [] $ %{} 'TestEntry (:name |resolves-ns-def-and-fallbacks)
            :code $ quote $ let
                multi-ir "|{} (:configs $ {} (:init-fn |app.main/main!)) (:meta $ {} (:calcit-version |0.78.0) (:package |app) (:schema-version 1)) (:sources $ {} (|app.main $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.main) (:defs $ {} (|helper $ {} (:doc |) (:hash |h1) (:head |defn) (:kind :fn) (:deps $ []) (:source $ quote $ defn helper () 1) (:types $ [])) (|main! $ {} (:doc |) (:hash |h2) (:head |defn) (:kind :fn) (:deps $ []) (:source $ quote $ defn main! () (helper)) (:types $ [])))) (|app.schema $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.schema) (:defs $ {} (|encode-op $ {} (:doc |) (:hash |h3) (:head |defn) (:kind :fn) (:deps $ []) (:source $ quote $ defn encode-op () 1) (:types $ [])) (|parse-server-op $ {} (:doc |) (:hash |h4) (:head |defn) (:kind :fn) (:deps $ []) (:source $ quote $ defn parse-server-op () 2) (:types $ [])))))"
                program $ parse-program multi-ir
              assert= (Some |app.schema/parse-server-op)
                resolve-query-target program (Some |app.schema) (Some |parse-server-op)
              assert= (Some |app.schema/encode-op)
                resolve-query-target program (Some |app.schema) None
              assert= (Some |app.schema/encode-op)
                resolve-query-target program (Some |app.schema) (Some |missing-def)
              assert= (Some |app.main/main!)
                resolve-query-target program (Some |app.main) None
              assert= None $ resolve-query-target program (Some |missing.ns) (Some |parse-server-op)
              assert= None $ resolve-query-target program None None
              assert= (Some |app.schema/parse-server-op)
                resolve-query-target program None $ Some |app.schema/parse-server-op
        'resolve-type-ref $ %{} 'CodeEntry
          :doc "|Resolves a nominal type or trait name from metadata or a type expression to a known ns/def id."
          :code $ quote $ defn resolve-type-ref (program ns-name token)
            if
              or (.empty? token) (= token |->) (= token |$) (= token |&) (.starts-with? token |:)
              , None $ match (lookup-def program token)
                (:some _) (Some token)
                (:none)
                  match
                    .get (:namespaces program) ns-name
                    (:some ns-info)
                      resolve-leaf (:namespaces program) ns-info token
                    (:none)
                      let
                          core-id $ def-id |calcit.core token
                        if
                          .some? $ lookup-def program core-id
                          Some core-id
                          , None
          :schema $ quote $ Fn Program String String
            -> $ Option String
          :tests $ [] $ %{} 'TestEntry (:name |nominal-and-trait-targets)
            :code $ quote $ let
                p $ parse-program "|{} (:sources $ {} (|app.main $ {} (:origin :project) (:ns-code $ quote $ ns app.main) (:defs $ {} (|Point $ {} (:head |defstruct) (:source $ quote $ defstruct Point (:x Number))) (|Coord $ {} (:head |defstruct) (:source $ quote $ defstruct Coord (:x Number))))) (|calcit.core $ {} (:origin :core) (:ns-code $ quote $ ns calcit.core) (:defs $ {} (|Show $ {} (:head |deftrait) (:source $ quote $ deftrait Show)) (|Option $ {} (:head |defenum) (:source $ quote $ defenum Option (:none))) (|-> $ {} (:head |defmacro) (:source $ quote $ defmacro -> (x) x)))))"
              assert= (resolve-type-ref p |app.main |calcit.core/Show) (Some |calcit.core/Show)
              assert= (resolve-type-ref p |app.main |app.main/Coord) (Some |app.main/Coord)
              assert= (resolve-type-ref p |app.main |Point) (Some |app.main/Point)
              assert= (resolve-type-ref p |app.main |Option) (Some |calcit.core/Option)
              assert= (resolve-type-ref p |app.main |Number) None
              assert= (resolve-type-ref p |app.main |->) None
              assert= (resolve-type-ref p |app.main |:generics) None
              assert= (resolve-type-ref p |app.main |Missing) None
        'resolve-with $ %{} 'CodeEntry
          :doc "|Like `resolve-leaf` with the namespace imports already read."
          :code $ quote $ defn resolve-with (namespaces imports ns-info leaf)
            let
                aliases $ .unwrap-or (.get imports :aliases) ({})
                refers $ .unwrap-or (.get imports :refers) ({})
                slash $ .unwrap-or (.find-index leaf |/) -1
                candidate $ if
                  and (> slash 0)
                    < slash $ dec $ .len leaf
                  let
                      head $ .slice leaf 0 $ Some slash
                      tail $ .slice leaf (inc slash) None
                    def-id
                      .unwrap-or (.get aliases head) head
                      , tail
                  .unwrap-or (.get refers leaf)
                    if
                      .contains-key? (:defs ns-info) leaf
                      def-id (:name ns-info) leaf
                      def-id |calcit.core leaf
                parts $ split-id candidate
                known? $ -> namespaces
                  .get $ .unwrap-or (.get parts 0) |
                  .map $ fn (target)
                    .contains-key? (:defs target)
                      .unwrap-or (.get parts 1) |
                  .unwrap-or false
              if known? (Some candidate) None
          :schema $ quote $ Fn (Map String NsInfo)
            Map Tag $ Map String String
            , NsInfo String
              -> $ Option String
        'sample-ir $ %{} 'CodeEntry
          :doc "|Small `calcit ir --sources-only` artifact used by tests."
          :code $ quote $ def sample-ir "|{} (:configs $ {} (:init-fn |app.main/main!) (:reload-fn |app.main/reload!)) (:meta $ {} (:calcit-version |0.32.1) (:package |app) (:schema-version 1)) (:sources $ {} (|app.main $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.main) (:defs $ {} (|double $ {} (:doc |) (:hash |md5:1) (:head |defn) (:kind :fn) (:schema \"|Fn Number $ -> Number\") (:type \"|Fn Number $ -> Number\") (:deps $ []) (:source $ quote $ defn double (n) (* n 2)) (:types $ [] ([] |3 |Number) ([] |3.1 |Dynamic))) (|main! $ {} (:doc |) (:hash |md5:2) (:head |defn) (:kind :fn) (:schema \"|Fn $ -> Number\") (:type \"|Fn $ -> Number\") (:deps $ [] |app.main/double) (:source $ quote $ defn main! () (double 21)) (:types $ [] ([] |3 |Number))))))"
          :schema $ quote String
        'sample-snapshot $ %{} 'CodeEntry (:doc "|Small Snapshot used by tests.")
          :code $ quote $ def sample-snapshot "|{} (:package |app) (:entries $ {} (:default $ {} (:init-fn 'app.main/main!))) (:files $ {} ('app.main $ %{} 'FileEntry (:ns $ %{} 'NsEntry (:doc |) (:code $ quote $ ns app.main)) (:defs $ {} ('double $ %{} 'CodeEntry (:doc |) (:code $ quote $ defn double (n) (* n 2)) (:schema $ quote $ Fn Number $ -> Number)) ('main! $ %{} 'CodeEntry (:doc |) (:code $ quote $ defn main! () (double 21)) (:schema $ quote $ Fn $ -> Number)))))"
          :schema $ quote String
        'search-defs $ %{} 'CodeEntry
          :doc "|Fuzzy search over definition ids for quick open: query characters must appear in order; project definitions, name matches, prefixes and shorter ids rank first."
          :code $ quote $ defn search-defs (program query limit)
            let
                q $ .trim query
              ->
                all-defs $ :namespaces program
                .flat-map $ fn (info)
                  let
                      score $ fuzzy-score q (:id info) (:name info)
                      project? $ -> (:namespaces program)
                        .get $ :ns info
                        .map $ fn (ns-info)
                          = :project $ :origin ns-info
                        .unwrap-or false
                    if (< score 0) ([])
                      [] $ SearchHit :score
                        if project? (+ score 30) score
                        , :id $ :id info
                .sort $ fn (a b)
                  if
                    = (:score a) (:score b)
                    .compare (:id a) (:id b)
                    - (:score b) (:score a)
                .take limit
                .map $ fn (hit) (:id hit)
          :schema $ quote $ Fn Program String Number
            -> $ List String
          :tests $ [] $ %{} 'TestEntry (:name |fuzzy-quick-open)
            :code $ quote $ let
                program $ parse-program sample-ir
              assert= ([] |app.main/double) (search-defs program |dbl 10)
              assert= ([] |app.main/main! |app.main/double) (search-defs program |main 10)
              assert= 2 $ .len $ search-defs program | 10
        'shape-detail-segments $ %{} 'CodeEntry
          :doc "|Splits a shape type detail string into plain text and clickable nominal type link segments."
          :code $ quote $ defn shape-detail-segments (program ns-name detail)
            let
                n $ .len detail
                push-plain $ fn (segs buf)
                  fn-type $ Fn (List TypeSegment) String $ -> (List TypeSegment)
                  if (.empty? buf) segs $ .append segs $ TypeSegment :text buf :target None
              loop
                  i 0
                  segs $ []
                  plain |
                  tok |
                if (>= i n)
                  if (.empty? tok) (push-plain segs plain)
                    match (resolve-type-ref program ns-name tok)
                      (:some target)
                        .append (push-plain segs plain)
                          TypeSegment :text tok :target $ Some target
                      (:none)
                        push-plain segs $ str plain tok
                  let
                      ch $ .slice detail i $ Some (inc i)
                    if (type-delim? ch)
                      if (.empty? tok)
                        recur (inc i) segs (str plain ch) |
                        match (resolve-type-ref program ns-name tok)
                          (:some target)
                            recur (inc i)
                              .append (push-plain segs plain)
                                TypeSegment :text tok :target $ Some target
                              , ch |
                          (:none)
                            recur (inc i) segs (str plain tok ch) |
                      recur (inc i) segs plain $ str tok ch
          :schema $ quote $ Fn Program String String
            -> $ List TypeSegment
          :tests $ [] $ %{} 'TestEntry (:name |segments-with-nominal-links)
            :code $ quote $ let
                p $ parse-program "|{} (:sources $ {} (|app.main $ {} (:origin :project) (:ns-code $ quote $ ns app.main) (:defs $ {} (|Point $ {} (:head |defstruct) (:source $ quote $ defstruct Point (:x Number))) (|Coord $ {} (:head |defstruct) (:source $ quote $ defstruct Coord (:x Number))))) (|calcit.core $ {} (:origin :core) (:ns-code $ quote $ ns calcit.core) (:defs $ {} (|Option $ {} (:head |defenum) (:source $ quote $ defenum Option (:none))) (|-> $ {} (:head |defmacro) (:source $ quote $ defmacro -> (x) x)))))"
              assert= (shape-detail-segments p |app.main |Number)
                [] $ TypeSegment :text |Number :target None
              assert= (shape-detail-segments p |app.main "|List app.main/Coord")
                [] (TypeSegment :text "|List " :target None)
                  TypeSegment :text |app.main/Coord :target $ Some |app.main/Coord
              assert= (shape-detail-segments p |app.main "|Fn app.main/Coord (Option Point) $ -> Number")
                [] (TypeSegment :text "|Fn " :target None)
                  TypeSegment :text |app.main/Coord :target $ Some |app.main/Coord
                  TypeSegment :text "| (" :target None
                  TypeSegment :text |Option :target $ Some |calcit.core/Option
                  TypeSegment :text "| " :target None
                  TypeSegment :text |Point :target $ Some |app.main/Point
                  TypeSegment :text "|) $ -> Number" :target None
        'sorted-values $ %{} 'CodeEntry (:doc "|Values of a map ordered by key.")
          :code $ quote $ defn sorted-values (m)
            -> m .keys .to-list
              .sort $ fn (a b) (.compare a b)
              .flat-map $ fn (k)
                match (.get m k)
                  (:some v) ([] v)
                  (:none) ([])
          :schema $ quote $ Fn (Map String V)
            -> $ List V
            :generics V
        'source-deps $ %{} 'CodeEntry
          :doc "|Definitions a Snapshot definition refers to, resolved from its symbol leaves."
          :code $ quote $ defn source-deps (namespaces ns-info info)
            let
                imports $ ns-imports $ code->tree (:code ns-info)
              ->
                cirru-leaves $ code->tree $ :source info
                .flat-map $ fn (leaf)
                  match (resolve-with namespaces imports ns-info leaf)
                    (:some id)
                      if
                        = id $ :id info
                        []
                        [] id
                    (:none) ([])
                .to-set
                .to-list
                .sort $ fn (a b) (.compare a b)
          :schema $ quote $ Fn (Map String NsInfo) NsInfo DefInfo
            -> $ List String
        'source-size $ %{} 'CodeEntry
          :doc "|Number of leaves in a definition's source, used as its area in charts."
          :code $ quote $ defn source-size (code)
            .len $ cirru-leaves $ code->tree code
          :schema $ quote $ Fn CirruNode (-> Number)
        'split-id $ %{} 'CodeEntry
          :doc "|Splits `ns/def` at the first slash; definition names may contain `/` themselves."
          :code $ quote $ defn split-id (id)
            match (.find-index id |/)
              (:some idx)
                []
                  .slice id 0 $ Some idx
                  .slice id (inc idx) None
              (:none) ([] id |)
          :schema $ quote $ Fn String
            -> $ List String
          :tests $ [] $ %{} 'TestEntry (:name |splits-at-first-slash)
            :code $ quote $ do
              assert= ([] |app.main |/) (split-id |app.main//)
              assert= ([] |respo.core |div) (split-id |respo.core/div)
        'strip-query-hash $ %{} 'CodeEntry
          :code $ quote $ defn strip-query-hash (s)
            let
                no-hash $ match (.find-index s |#)
                  (:some idx)
                    .slice s 0 $ Some idx
                  (:none) s
              match (.find-index no-hash |?)
                (:some idx)
                  .slice no-hash 0 $ Some idx
                (:none) no-hash
          :schema $ quote $ Fn String (-> String)
        'strip-suffix $ %{} 'CodeEntry
          :code $ quote $ defn strip-suffix (s suffix)
            if (.ends-with? s suffix)
              .slice s 0 $ Some $ - (.len s) (.len suffix)
              , s
          :schema $ quote $ Fn String String (-> String)
        'subsequence? $ %{} 'CodeEntry
          :code $ quote $ defn subsequence? (needle hay)
            if (.empty? needle) true $ match
              .find-index hay $ .unwrap-or (.first needle) |
              (:some idx)
                subsequence? (.rest needle)
                  .slice hay (inc idx) None
              (:none) false
          :schema $ quote $ Fn String String (-> Bool)
        'try-parse-edn $ %{} 'CodeEntry
          :code $ quote $ defn try-parse-edn (text)
            match (try-parse-cirru-list text)
              (:err msg) (Result :err msg)
              (:ok nodes)
                let
                    exprs $ .filter nodes $ fn (node)
                      not $ edn-comment? node
                  if
                    = (.len exprs) 1
                    match (.first exprs)
                      (:some expr) (decode-edn-node expr)
                      (:none) (Result :err "|Expected a single Cirru EDN expression")
                    Result :err "|Expected a single Cirru EDN expression"
          :schema $ quote $ Fn String
            -> $ Result RawEdn String
        'try-parse-program $ %{} 'CodeEntry
          :code $ quote $ defn try-parse-program (text)
            match (try-parse-edn text)
              (:err msg) (Result :err msg)
              (:ok data)
                if
                  .some? $ read-field data :sources
                  Result :ok $ parse-ir data
                  if
                    .some? $ read-field data :files
                    Result :ok $ parse-snapshot data
                    Result :err "|Expected program-ir.cirru with :sources, or a calcit.cirru Snapshot with :files"
          :schema $ quote $ Fn String
            -> $ Result Program String
        'type-delim? $ %{} 'CodeEntry
          :code $ quote $ defn type-delim? (ch)
            or (= ch "| ") (= ch |,) (= ch "|(") (= ch "|)") (= ch |[) (= ch |]) (= ch |{) (= ch |}) (= ch &tab) (= ch &newline)
          :schema $ quote $ Fn String (-> Bool)
        'update-section $ %{} 'CodeEntry
          :doc "|Sets one entry of a named section in the imports map."
          :code $ quote $ defn update-section (acc section k v)
            .assoc acc section $ .assoc
              .unwrap-or (.get acc section) ({})
              , k v
          :schema $ quote $ Fn
            Map Tag $ Map String String
            , Tag String String
              -> $ Map Tag $ Map String String
        'url-query-spec $ %{} 'CodeEntry
          :doc "|Returns the remote repo/url spec from a parsed UrlQuery, preferring :repo over :url."
          :code $ quote $ defn url-query-spec (query)
            match (:repo query)
              (:some repo) (Some repo)
              (:none) (:url query)
          :schema $ quote $ Fn UrlQuery
            -> $ Option String
      :ns $ %{} 'NsEntry
        :doc "|Reads `calcit ir` artifacts and Snapshots into the viewer's Program data."
        :code $ quote $ ns app.program
          :require $ app.types :refer $ Program NsInfo DefInfo EntryInfo TestInfo ShapeItem ShapeInfo TypeSegment UrlQuery
    'app.prompt $ %{} 'FileEntry
      :defs $ {}
        'compose-prompt $ %{} 'CodeEntry
          :doc "|Markdown prompt from the user's question and the open panels, for pasting into an AI agent."
          :code $ quote $ defn compose-prompt (program prefs file-name)
            let
                question $ .trim $ :prompt-draft prefs
                stack $ :stack prefs
                sections $ .map stack $ fn (id)
                  match (lookup-def program id)
                    (:some info)
                      def-section info $ :prompt-source? prefs
                    (:none) (str "|### `" id "|`\n\nNot found in the loaded file.\n")
                first-id $ .unwrap-or (.first stack) |ns/def
              .join-string
                []
                  if (.empty? question) "|(Write your question here.)" question
                  , | "|## Context" |
                    str "|- Project: `" (:package program) "|`, read from `" file-name "|`" $ if
                      = :ir $ :format program
                      str "| (calcit ir, Calcit " (:calcit-version program) "|)"
                      , "| (Snapshot, declared schemas only)"
                    str "|- Entry: `" (:init-fn program) "|`"
                    str "|- Open definitions, from the starting point inward: " $ if (.empty? stack) |none $ .join-string
                      .map stack $ fn (id) (str "|`" id "|`")
                      , "| → "
                    , | (.join-string sections &newline) "|## Useful commands" | "|```bash" (str "|calcit query def '" first-id |') (str "|calcit query context '" first-id "|' --format edn") (str "|calcit query type-at '" first-id "|' --path <path>") (str "|calcit query usages '" first-id |') "|```"
                , &newline
          :schema $ quote $ Fn app.types/Program Prefs String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |prompt-from-open-panels)
            :code $ quote $ let
                program $ parse-program sample-ir
                prefs $ Prefs :stack ([] |app.main/main! |app.main/double) :filter | :show-libs? false :inline-types? false :view :code :prompt-open? true :prompt-draft "|Why is n Dynamic?" :prompt-source? true :nav-hidden? false
                text $ compose-prompt program prefs |program-ir.cirru
              assert= true $ .starts-with? text "|Why is n Dynamic?"
              assert= true $ .includes? text "|`app.main/main!` → `app.main/double`"
              assert= true $ .includes? text "|- type at `3.1`: `Dynamic`"
              assert= true $ .includes? text "|defn double (n)"
              assert= false $ .includes?
                compose-prompt program (assoc prefs :prompt-source? false) |program-ir.cirru
                , "|defn double (n)"
        'def-section $ %{} 'CodeEntry
          :doc "|Markdown for one definition: signature, doc, Dynamic spots and optionally the source."
          :code $ quote $ defn def-section (info with-source?)
            let
                dynamic-paths $ -> (:types info)
                  .filter-kv $ fn (path t) (.includes? t |Dynamic)
                  .keys
                  .to-list
                  .sort $ fn (a b) (.compare a b)
              ->
                []
                  str "|### `" (:id info) "|`\n"
                  str "|- schema: `"
                    .unwrap-or (:schema info) |none
                    , "|`"
                  match (:type info)
                    (:some t)
                      if
                        = (:type info) (:schema info)
                        , | $ str "|\n- compiler type: `" t "|`"
                    (:none) |
                  if
                    .empty? $ :doc info
                    , | $ str "|- doc: " $ :doc info
                  .join-string
                    .map dynamic-paths $ fn (path)
                      str "|- type at `" path "|`: `"
                        .unwrap-or
                          .get (:types info) path
                          , |
                        , "|`"
                    , &newline
                  if with-source?
                    str "|\n```cirru\n"
                      .trim $ format-cirru $ []
                        code->tree $ :source info
                      , "|\n```"
                    , |
                .filter $ fn (line)
                  not $ .empty? line
                .join-string &newline
          :schema $ quote $ Fn app.types/DefInfo Bool (-> String)
      :ns $ %{} 'NsEntry
        :doc "|Composes prompts to paste into an AI agent; nothing is sent from the viewer."
        :code $ quote $ ns app.prompt
          :require
            app.types :refer $ Prefs
            app.program :refer $ lookup-def code->tree parse-program sample-ir
    'app.types $ %{} 'FileEntry
      :defs $ {}
        'CodeCtx $ %{} 'CodeEntry
          :doc "|What rendering one definition's source needs: where symbols resolve and which panel opens next."
          :code $ quote $ defstruct CodeCtx
            :namespaces $ Map String app.types/NsInfo
            :ns-info app.types/NsInfo
            :imports $ Map Tag $ Map String String
            :types $ Map String String
            :self String
            :next-idx Number
            :inline-types? Bool
          :schema $ quote StructDef
        'DefInfo $ %{} 'CodeEntry
          :doc "|One definition as shown by the viewer, from `calcit ir` `:sources` or a Snapshot."
          :code $ quote $ defstruct DefInfo (:id String) (:ns String) (:name String) (:doc String) (:head String) (:kind String) (:source CirruNode)
            :schema $ Option String
            :type $ Option String
            :deps $ List String
            :calls $ List String
            :callers $ List String
            :referenced-by $ List String
            :types $ Map String String
            :hash String
            :error $ Option String
            :size Number
            :tests $ List app.types/TestInfo
            :layer $ Option String
            :features $ List String
            :traits $ List String
            :implementors $ List String
            :shape $ Option app.types/ShapeInfo
          :schema $ quote StructDef
        'EntryInfo $ %{} 'CodeEntry
          :doc "|A program entry from the Snapshot: where it starts and reloads."
          :code $ quote $ defstruct EntryInfo (:name String) (:init-fn String) (:reload-fn String) (:description String)
          :schema $ quote StructDef
        'NsInfo $ %{} 'CodeEntry
          :doc "|A namespace with its definitions; `:origin` is `:project`, `:dep` or `:core`."
          :code $ quote $ defstruct NsInfo (:name String) (:origin Tag) (:doc String) (:code CirruNode)
            :defs $ Map String app.types/DefInfo
          :schema $ quote StructDef
        'Op $ %{} 'CodeEntry (:doc "|Store operations.")
          :code $ quote $ defenum Op (:load app.types/Program String Number) (:error String) (:open Number String) (:close Number) (:filter String) (:toggle-libs) (:toggle-inline-types) (:restore app.types/Prefs) (:watching String) (:stop-watching) (:view Tag) (:focus String) (:toggle-node String)
            :zoom $ Option String
            :prompt-draft String
            :toggle-prompt
            :toggle-prompt-source
            :copied Number
            :toggle-ns String
            :clear-changed
            :append String
            :truncate Number
            :back
            :forward
            :activate Number
            :toggle-collapse String
            :toggle-nav
            :palette-open
            :palette-close
            :palette-query String
            :palette-move Number
            :loading String
            :tree-root String
            :set-expanded $ Set String
            :sun-mode Tag
            :toggle-side String
            :resumable String
            :remote-input String
          :schema $ quote EnumDef
        'Prefs $ %{} 'CodeEntry (:doc "|View preferences kept in localStorage.")
          :code $ quote $ defstruct Prefs
            :stack $ List String
            :filter String
            :show-libs? Bool
            :inline-types? Bool
            :view Tag
            :prompt-open? Bool
            :prompt-draft String
            :prompt-source? Bool
            :nav-hidden? Bool
          :schema $ quote StructDef
        'Program $ %{} 'CodeEntry
          :doc "|Loaded program; `:users` maps a definition id to the definitions that reference it."
          :code $ quote $ defstruct Program (:package String) (:calcit-version String) (:format Tag) (:init-fn String)
            :namespaces $ Map String app.types/NsInfo
            :users $ Map String $ List String
            :entries $ List app.types/EntryInfo
          :schema $ quote StructDef
        'ShapeInfo $ %{} 'CodeEntry
          :doc "|Structured shape metadata for a struct, enum, union, or trait."
          :code $ quote $ defstruct ShapeInfo (:kind String)
            :items $ List app.types/ShapeItem
          :schema $ quote StructDef
        'ShapeItem $ %{} 'CodeEntry
          :doc "|One field, variant, member, or method in a nominal type or trait shape."
          :code $ quote $ defstruct ShapeItem (:name String) (:detail String)
          :schema $ quote StructDef
        'Store $ %{} 'CodeEntry
          :doc "|Application state. `:stack` holds the definition ids of the open panels from left to right."
          :code $ quote $ defstruct Store
            :program $ Option app.types/Program
            :error $ Option String
            :file-name String
            :loaded-at Number
            :changed $ Set String
            :prefs app.types/Prefs
            :watching $ Option String
            :resumable $ Option String
            :expanded $ Set String
            :zoom $ Option String
            :copied-at Number
            :ns-toggled $ Set String
            :history $ List $ List String
            :future $ List $ List String
            :active Number
            :collapsed $ Set String
            :palette $ Option String
            :palette-idx Number
            :loading $ Option String
            :tree-root $ Option String
            :sun-mode Tag
            :side-toggled $ Set String
            :remote-input String
          :schema $ quote StructDef
        'TestInfo $ %{} 'CodeEntry (:doc "|A test attached to a definition.")
          :code $ quote $ defstruct TestInfo (:name String) (:source CirruNode)
          :schema $ quote StructDef
        'TypeSegment $ %{} 'CodeEntry
          :doc "|One text segment in a rendered type expression, optionally linking to a definition id."
          :code $ quote $ defstruct TypeSegment (:text String)
            :target $ Option String
          :schema $ quote StructDef
        'UrlQuery $ %{} 'CodeEntry
          :doc "|Parsed URL query parameters for remote repo deep-linking (?repo=, ?url=, ?ns=, ?def=)."
          :code $ quote $ defstruct UrlQuery
            :repo $ Option String
            :url $ Option String
            :ns $ Option String
            :def $ Option String
          :schema $ quote StructDef
        'ViewTab $ %{} 'CodeEntry
          :code $ quote $ defstruct ViewTab (:tag Tag) (:label String)
          :schema $ quote StructDef
        'parse-prefs $ %{} 'CodeEntry
          :doc "|Parse saved preference text as data, fully validate fields, and rebuild local Prefs; serialized Struct names do not prove nominal identity."
          :code $ quote $ defn parse-prefs (text)
            match (try-parse-cirru-edn-as text app.types/Prefs)
              (:ok prefs) prefs
              (:err msg) (raise msg)
          :schema $ quote $ Fn String (-> Prefs)
          :tests $ [] $ %{} 'TestEntry (:name |saved-preferences-roundtrip)
            :code $ quote $ let
                prefs $ struct-with (:prefs app.updater/store)
                  :stack $ [] |app.main/render-app!
                  :prompt-draft "|中文😀"
                restored $ parse-prefs $ format-cirru-edn prefs
              assert= prefs restored
              assert |restored-local-Prefs $ &struct:matches? restored Prefs
              , &unit
      :ns $ %{} 'NsEntry (:doc "|Data types shared by the viewer.")
        :code $ quote $ ns app.types
    'app.updater $ %{} 'FileEntry
      :defs $ {}
        'active-def-id $ %{} 'CodeEntry
          :doc "|Returns the definition id of the currently active panel, if any."
          :code $ quote $ defn active-def-id (store)
            let
                stack $ :stack $ :prefs store
              match
                .get stack $ :active store
                (:some id) (Some id)
                (:none) (.last stack)
          :schema $ quote $ Fn Store
            -> $ Option String
        'apply-op $ %{} 'CodeEntry
          :doc "|Applies one operation to the store, without navigation history."
          :code $ quote $ defn apply-op (store op)
            match op
              (:load program file-name time)
                let
                    kept $ .filter
                      :stack $ :prefs store
                      fn (id)
                        .some? $ lookup-def program id
                    stack $ if (.empty? kept)
                      if
                        .some? $ lookup-def program $ :init-fn program
                        [] $ :init-fn program
                        []
                      , kept
                  -> store
                    assoc :changed $ changed-ids (:program store) program
                    assoc :program $ Some program
                    assoc :error None
                    assoc :file-name file-name
                    assoc :loaded-at time
                    assoc :loading None
                    update-prefs $ fn (prefs) (assoc prefs :stack stack)
              (:error message)
                -> store
                  assoc :error $ Some message
                  assoc :loading None
              (:loading file-name)
                assoc store :loading $ Some file-name
              (:tree-root id)
                -> store
                  assoc :tree-root $ Some id
                  assoc :expanded $ #{}
              (:set-expanded keys) (assoc store :expanded keys)
              (:sun-mode mode) (assoc store :sun-mode mode)
              (:toggle-side key)
                assoc store :side-toggled $ if
                  .includes? (:side-toggled store) key
                  .exclude (:side-toggled store) key
                  .include (:side-toggled store) key
              (:open idx id)
                update-prefs store $ fn (prefs)
                  assoc prefs :stack $ .concat
                    .take (:stack prefs) idx
                    [] id
              (:close idx)
                update-prefs store $ fn (prefs)
                  assoc prefs :stack $ .take (:stack prefs) idx
              (:filter text)
                update-prefs store $ fn (prefs) (assoc prefs :filter text)
              (:toggle-libs)
                update-prefs store $ fn (prefs)
                  assoc prefs :show-libs? $ not $ :show-libs? prefs
              (:toggle-inline-types)
                update-prefs store $ fn (prefs)
                  assoc prefs :inline-types? $ not $ :inline-types? prefs
              (:restore prefs) (assoc store :prefs prefs)
              (:watching file-name)
                -> store
                  assoc :watching $ Some file-name
                  assoc :resumable None
              (:stop-watching) (assoc store :watching None)
              (:view view)
                update-prefs store $ fn (prefs) (assoc prefs :view view)
              (:focus id)
                update-prefs store $ fn (prefs)
                  -> prefs
                    assoc :stack $ [] id
                    assoc :view :code
              (:toggle-node key)
                assoc store :expanded $ if
                  .includes? (:expanded store) key
                  .exclude (:expanded store) key
                  .include (:expanded store) key
              (:zoom target) (assoc store :zoom target)
              (:prompt-draft text)
                update-prefs store $ fn (prefs) (assoc prefs :prompt-draft text)
              (:toggle-prompt)
                update-prefs store $ fn (prefs)
                  assoc prefs :prompt-open? $ not $ :prompt-open? prefs
              (:toggle-prompt-source)
                update-prefs store $ fn (prefs)
                  assoc prefs :prompt-source? $ not $ :prompt-source? prefs
              (:copied time) (assoc store :copied-at time)
              (:toggle-ns ns-name)
                assoc store :ns-toggled $ if
                  .includes? (:ns-toggled store) ns-name
                  .exclude (:ns-toggled store) ns-name
                  .include (:ns-toggled store) ns-name
              (:clear-changed)
                assoc store :changed $ #{}
              (:append id)
                update-prefs store $ fn (prefs)
                  -> prefs
                    assoc :stack $ .concat
                      .filter (:stack prefs)
                        fn (x) (not= x id)
                      [] id
                    assoc :view :code
              (:truncate idx)
                update-prefs store $ fn (prefs)
                  assoc prefs :stack $ .take (:stack prefs) (inc idx)
              (:back)
                match
                  .last $ :history store
                  (:some stack)
                    -> store
                      assoc :future $ .concat
                        [] $ :stack $ :prefs store
                        :future store
                      assoc :history $ .butlast $ :history store
                      update-prefs $ fn (prefs) (assoc prefs :stack stack)
                  (:none) store
              (:forward)
                match
                  .first $ :future store
                  (:some stack)
                    -> store
                      assoc :history $ .concat (:history store)
                        [] $ :stack $ :prefs store
                      assoc :future $ .rest $ :future store
                      update-prefs $ fn (prefs) (assoc prefs :stack stack)
                  (:none) store
              (:activate idx) (assoc store :active idx)
              (:toggle-collapse id)
                assoc store :collapsed $ if
                  .includes? (:collapsed store) id
                  .exclude (:collapsed store) id
                  .include (:collapsed store) id
              (:toggle-nav)
                update-prefs store $ fn (prefs)
                  assoc prefs :nav-hidden? $ not $ :nav-hidden? prefs
              (:palette-open)
                -> store
                  assoc :palette $ Some |
                  assoc :palette-idx 0
              (:palette-close) (assoc store :palette None)
              (:palette-query text)
                -> store
                  assoc :palette $ Some text
                  assoc :palette-idx 0
              (:palette-move delta)
                assoc store :palette-idx $ let
                    next $ + (:palette-idx store) delta
                  if (< next 0) 0 next
              (:resumable file-name)
                if
                  .some? $ :watching store
                  , store $ assoc store :resumable $ Some file-name
              (:remote-input text) (assoc store :remote-input text)
          :schema $ quote $ Fn Store Op (-> Store)
          :tests $ []
            %{} 'TestEntry (:name |history-back-forward)
              :code $ quote $ let
                  program $ parse-program sample-ir
                  loaded $ updater store $ Op :load program |program-ir.cirru 1
                  opened $ updater loaded $ Op :open 1 |app.main/double
                  back $ updater opened $ Op :back
                  forward $ updater back $ Op :forward
                assert= ([] |app.main/main!)
                  :stack $ :prefs back
                assert= ([] |app.main/main! |app.main/double)
                  :stack $ :prefs forward
                assert= 1 $ :active opened
                assert= ([])
                  :future $ updater back $ Op :open 1 |app.main/double
                assert= ([] |app.main/main!)
                  :stack $ :prefs $ updater opened (Op :truncate 0)
                assert= ([] |app.main/main! |app.main/double)
                  :stack $ :prefs $ updater loaded (Op :append |app.main/double)
            %{} 'TestEntry (:name |watching-state)
              :code $ quote $ let
                  offered $ updater store $ Op :resumable |program-ir.cirru
                  watching $ updater offered $ Op :watching |program-ir.cirru
                assert= (Some |program-ir.cirru) (:resumable offered)
                assert= None $ :resumable watching
                assert= (Some |program-ir.cirru) (:watching watching)
                assert= watching $ updater watching $ Op :resumable |other.cirru
                assert= None $ :watching $ updater watching (Op :stop-watching)
            %{} 'TestEntry (:name |open-load-and-refresh)
              :code $ quote $ let
                  program $ parse-program sample-ir
                  loaded $ updater store $ Op :load program |program-ir.cirru 1
                  opened $ updater loaded $ Op :open 1 |app.main/double
                  reopened $ updater opened $ Op :open 0 |app.main/double
                  app-ns $ .unwrap $ .get (:namespaces program) |app.main
                  double $ .unwrap $ .get (:defs app-ns) |double
                  edited $ assoc program :namespaces $ .assoc (:namespaces program) |app.main
                    assoc app-ns :defs $ .assoc (:defs app-ns) |double $ assoc double :doc |changed
                assert= ([] |app.main/main!)
                  :stack $ :prefs loaded
                assert= ([] |app.main/main! |app.main/double)
                  :stack $ :prefs opened
                assert= ([] |app.main/double)
                  :stack $ :prefs reopened
                assert= (#{}) (:changed loaded)
                assert= (#{} |app.main/double)
                  :changed $ updater opened $ Op :load edited |program-ir.cirru 2
                assert= ([] |app.main/main! |app.main/double)
                  :stack $ :prefs $ updater opened (Op :load edited |program-ir.cirru 2)
        'at-least $ %{} 'CodeEntry
          :code $ quote $ defn at-least (lo x)
            if (< x lo) lo x
          :schema $ quote $ Fn Number Number (-> Number)
        'changed-ids $ %{} 'CodeEntry
          :doc "|Definitions that differ from the previously loaded program; empty on the first load."
          :code $ quote $ defn changed-ids (previous program)
            match previous
              (:none) (#{})
              (:some old)
                if
                  not= (:format old) (:format program)
                  #{}
                  ->
                    all-defs $ :namespaces program
                    .filter $ fn (info)
                      match
                        lookup-def old $ :id info
                        (:some prev) (not= prev info)
                        (:none) true
                    .map $ fn (info) (:id info)
                    .to-set
          :schema $ quote $ Fn (Option app.types/Program) app.types/Program
            -> $ Set String
        'store $ %{} 'CodeEntry (:doc "|Initial store.")
          :code $ quote $ def store
            Store :program None :error None :file-name | :loaded-at 0 :changed (#{}) :watching None :resumable None :expanded (#{}) :zoom None :copied-at 0 :ns-toggled (#{}) :history ([]) :future ([]) :active 0 :collapsed (#{}) :palette None :palette-idx 0 :loading None :tree-root None :sun-mode :calls :side-toggled (#{}) :prefs
              Prefs :stack ([]) :filter | :show-libs? false :inline-types? false :view :code :prompt-open? false :prompt-draft | :prompt-source? true :nav-hidden? false
              , :remote-input |
          :schema $ quote Store
        'update-prefs $ %{} 'CodeEntry (:doc "|Applies `f` to the view preferences.")
          :code $ quote $ defn update-prefs (store f)
            assoc store :prefs $ f $ :prefs store
          :schema $ quote $ Fn Store
            Fn Prefs $ -> Prefs
            -> Store
        'updater $ %{} 'CodeEntry
          :doc "|Applies one operation and records panel stack changes as navigation history; the last panel becomes the active one."
          :code $ quote $ defn updater (store op)
            let
                before $ :stack $ :prefs store
                next $ apply-op store op
                after $ :stack $ :prefs next
                navigated? $ match op
                  (:back) true
                  (:forward) true
                  _ false
              if (= before after) next $ -> next
                assoc :active $ at-least 0 $ dec (.len after)
                assoc :collapsed $ .filter (:collapsed next)
                  fn (id) (.includes? after id)
                assoc :history $ if navigated? (:history next)
                  .take-last
                    .concat (:history next) ([] before)
                    , 50
                assoc :future $ if navigated? (:future next) ([])
          :schema $ quote $ Fn Store Op (-> Store)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater $ :require
          app.types :refer $ Store Prefs Op DefInfo
          app.program :refer $ all-defs lookup-def parse-program sample-ir
