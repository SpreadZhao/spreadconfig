;;; Theme

(defparameter *system-palette*
  (let ((cl-json:*json-identifier-name-to-lisp* #'string-upcase))
    (cl-json:decode-json-from-string
     (uiop:read-file-string (merge-pathnames "../../palette.json" *load-truename*)))))

(defun system-color (key)
  (str:concat "#" (or (cdr (assoc key *system-palette*))
                      (error "Unknown palette color ~a" key))))

(defparameter *ui-row-height* 20)

(defparameter *ui-row-css*
  (format nil
    "body {
       --row-height: ~dpx;
       font-size: 14pt;
       line-height: var(--row-height);
     }" *ui-row-height*))

(define-configuration buffer
  ((style (str:concat %slot-value%
                      "*, *::before, *::after { border-radius: 0 !important; }"))))

;;; Browser

(when (uiop:getenv "WAYLAND_DISPLAY")
  (setf (uiop:getenv "DISPLAY") ""))

(defmethod initialize-instance :after ((interface cef:interface) &key)
  (push "--password-store=basic" (cef:launch-options interface))
  (when (uiop:getenv "WAYLAND_DISPLAY")
    (push "--ozone-platform=wayland" (cef:launch-options interface))
    (push "--enable-wayland-ime" (cef:launch-options interface))
    (push "--wayland-text-input-version=3" (cef:launch-options interface))))

(defparameter *audio-indicator-dir*
  (uiop:subpathname (uiop:pathname-directory-pathname *load-truename*)
                    "audio-indicator/"))

(defparameter *audio-monitor-script*
  (uiop:read-file-string (merge-pathnames "monitor.js" *audio-indicator-dir*)))

(define-configuration nyxt/renderer/cef:cef-browser
  ((nyxt/renderer/cef:web-extension-paths
    (cons *audio-indicator-dir* %slot-value%))))

(define-configuration browser
  ((search-engines
    (cons (make-instance 'search-engine
                         :name "Google"
                         :shortcut "g"
                         :control-url "https://www.google.com/search?q=~a")
          %slot-value%))
   (external-editor-program "footclient -a lick-foot -- nvim +let&l:wrap=1 --")
   (theme
    (make-instance 'theme:theme
                   :font-family "'Noto Sans', 'Noto Sans CJK SC', 'Noto Sans CJK TC', 'Noto Sans CJK JP', 'Noto Sans CJK KR', 'Symbols Nerd Font Mono', 'Noto Color Emoji', sans-serif"
                   :monospace-font-family "'Noto Sans Mono', 'Noto Sans Mono CJK SC', 'Noto Sans Mono CJK TC', 'Noto Sans Mono CJK JP', 'Noto Sans Mono CJK KR', 'Symbols Nerd Font Mono', 'Noto Color Emoji', monospace"
                   :background-color (system-color :theme_background)
                   :background-color- (system-color :theme_bright_background)
                   :surface-color (system-color :theme_background)
                   :on-background-color (system-color :theme_white)
                   :primary-color (system-color :theme_blue)
                   :primary-color+ (system-color :theme_bright_blue)
                   :heading-color (system-color :theme_yellow)
                   :secondary-color (system-color :theme_bright_background)
                   :on-secondary-color (system-color :theme_white)
                   :button-color (system-color :theme_bright_background)
                   :action-color (system-color :theme_cyan)
                   :success-color (system-color :theme_green)
                   :highlight-color (system-color :theme_bright_yellow)
                   :warning-color (system-color :theme_bright_red)))))

(defun expand-home-path (path)
  (if (uiop:string-prefix-p "~/" path)
      (str:concat (uiop:native-namestring (user-homedir-pathname)) (subseq path 2))
      path))

;; CLI and socket opens pass schemeless paths to CEF, which defaults them to http://.
(defmethod ffi-buffer-load :around ((buffer web-buffer) url)
  (let* ((uri (ignore-errors (url url)))
         (path (and uri (quri:uri-path uri))))
    (call-next-method
     buffer
     (if (and uri
              (null (quri:uri-scheme uri))
              (null (quri:uri-host uri))
              (stringp path)
              (or (uiop:string-prefix-p "/" path)
                  (uiop:string-prefix-p "~/" path)))
         (quri:make-uri-file :path (expand-home-path path)
                             :query (quri:uri-query uri)
                             :fragment (quri:uri-fragment uri))
         url))))

(defmethod initialize-instance :around
    ((object url-or-query) &rest initargs &key data &allow-other-keys)
  (let* ((trimmed (and (stringp data) (str:trim data)))
         (expanded (and trimmed (uiop:string-prefix-p "~/" trimmed)
                        (expand-home-path trimmed))))
    (if (and expanded
             (ignore-errors (uiop:file-exists-p (uiop:parse-native-namestring expanded))))
        (apply #'call-next-method object :data expanded initargs)
        (call-next-method))))

;;; Keybindings

;; `hint-mode' precedes `base-mode' in `web-buffer' keymaps.
(define-configuration nyxt/mode/hint:hint-mode
  ((keyscheme-map
    (handler-bind ((keymaps:override-existing-binding #'muffle-warning))
      (define-keyscheme-map "hint-mode" (list :import %slot-value%)
        nyxt/keyscheme:cua
        '("C-j" nil))))))

(define-configuration base-mode
  ((keyscheme-map
    (define-keyscheme-map "base-mode" (list :import %slot-value%)
      nyxt/keyscheme:cua
      '("C-j" switch-buffer-next
        "C-k" switch-buffer-previous
        "C-e" reorder-buffers)))))

;;; Renderer

(defmethod cef:add-listener :around
    ((buffer web-buffer) (event (eql :did-redirect-navigation)) callback &key once-p)
  ;; cl-cef reports both UI-thread navigations and IO-thread resource redirects here.
  (call-next-method buffer event
                    (lambda (view data)
                      (when (cef:on-ui-thread-p)
                        (funcall callback view data)))
                    :once-p once-p))

(defmethod cef:set-corner-radius :around ((view cef:view) radius)
  (declare (ignore radius))
  (call-next-method view 0))

(defmethod ffi-buffer-set-insets :around ((buffer buffer) &key &allow-other-keys)
  (call-next-method buffer))

(defmethod ffi-window-set-viewport-frame :around ((window window) &key &allow-other-keys)
  (call-next-method window :enabled-p nil :top 0 :left 0 :right 0 :bottom 0
                    :corner-radius 0 :blur-radius 0))

(defmethod ffi-buffer-set-safe-area-insets :around
    ((page web-buffer) &key (left 0) (bottom 0) (right 0) &allow-other-keys)
  (multiple-value-bind (left-p right-p)
      (alexandria:when-let ((window (window page))) (nyxt::page-adjacent-sides window))
    (call-next-method page :bottom bottom
                      :left (if left-p left 0)
                      :right (if right-p right 0))))

;; CEF also publishes the top inset when navigation finishes.
(defmethod nyxt/renderer/cef::publish-safe-area-top :around ((page web-buffer) top)
  (declare (ignore top))
  (call-next-method page 0))

(defun forward-key-to-page (sender event next)
  (let* ((window (window sender))
         (page (and window (buffer window))))
    (if (and page (not (dead-buffer-p page)))
        (nyxt/renderer/cef::on-signal-key-press-event page event)
        (funcall next))))

(defmethod nyxt/renderer/cef::on-signal-key-press-event :around ((sender status-buffer) event)
  (forward-key-to-page sender event #'call-next-method))

(defmethod nyxt/renderer/cef::on-signal-key-press-event :around
    ((sender nyxt/mode/buffer-listing:buffer-listing-panel) event)
  (forward-key-to-page sender event #'call-next-method))

;;; Status bar

(defmethod format-status-url :around ((status status-buffer))
  (let* ((page (buffer (window status)))
         (url (url page))
         (scheme (quri:uri-scheme url)))
    (spinneret:with-html
      (when (nosave-buffer-p page)
        (:span :class "nosave" :title "This buffer leaves no browsing record."
               (:raw (glyph-nosave status))))
      (:nbutton :buffer status :callback-id "status-set-url"
                :title (title page)
                :text (:span :class scheme
                        (when (equal scheme "http") "! ")
                        (render-url url))
                `(nyxt:set-url (buffer (window ,status)))))))

(define-configuration status-buffer
  ((show-tabs-p nil)
   (height *ui-row-height*)
   (style (str:concat %slot-value% *ui-row-css*
           "#container, #controls, #buffers, #url, #url button, #modes, #modes button,
            #controls button, #new-buffer, #url > .nosave, #url > .nosave svg { height: 100%; }
            #container, #controls, #buffers, #url { gap: 0; padding: 0; }
            #url { padding: 0 4px; }
            #url button[data-message] span { display: none; }
            #url button[data-message]::before { content: attr(data-message); }
            #url button[data-hover]::before { content: '→ ' attr(data-message); }
            #url button, #url > span:not(.loading), #modes, #modes button { font: inherit; }
            #modes { max-width: 40%; }
            #modes button { padding: 0 2px; }
            #controls button, #new-buffer { width: var(--row-height); }
            #controls svg, #new-buffer svg { height: 100%; transform: none; }
            #modes .mode-delta { transform: scaleY(0.65); }"
           (theme:themed-css (theme *browser*)
             `("#url .https" :color ,theme:success-color)
             `("#url .http" :color ,theme:action-color)
             `("#url button[data-hover]::before" :color ,theme:primary-color))))))

(define-configuration message-buffer
  ((height 0)))

(defvar *page-context-links* (make-hash-table :weakness :key :synchronized t))
(defvar *page-context-menu-links* (make-hash-table :weakness :key :synchronized t))
(defvar *tab-audio-frames* (make-hash-table :weakness :key :synchronized t))
(defvar *tab-muted* (make-hash-table :weakness :key :synchronized t))
(defvar *tab-audio-lock* (bt:make-lock "nyxt-tab-audio"))
(defvar *tab-panel-refresh-lock* (bt:make-lock "nyxt-tab-panel-refresh"))

(declaim (ftype (function (t t) t) update-tab-audio))

;; cl-cef omits DOM targets from `:context-menu' and has no audio event, so pages relay both via `:hover'.
(defmethod cef:add-listener :around
    ((buffer web-buffer) (event (eql :hover)) callback &key once-p)
  (if (panel-buffer-p buffer)
      (call-next-method)
      (call-next-method buffer event
                        (lambda (view data)
                          (let ((url (cdr (assoc :url data))))
                            (cond
                              ((and (stringp url) (uiop:string-prefix-p "!ctx:" url))
                               (let ((link (subseq url 5)))
                                 (setf (gethash view *page-context-links*)
                                       (and (plusp (length link)) link))))
                              ((and (stringp url) (uiop:string-prefix-p "!audio:" url))
                               (update-tab-audio view (subseq url 7)))
                              (t (funcall callback view data)))))
                        :once-p once-p)))

(defun populate-page-context-menu (buffer)
  (remhash buffer *page-context-menu-links*)
  (alexandria:when-let ((link (gethash buffer *page-context-links*)))
    (when (plusp (hash-table-count nyxt/renderer/cef::*context-menu-commands-by-id*))
      (cef:menu-add-separator))
    ;; Stay inside CEF's 26500..28500 user ID range without colliding with Nyxt's 26500+ IDs.
    (cef:menu-add-item 27500 "Copy Link")
    (setf (gethash buffer *page-context-menu-links*) link)))

(defun run-page-context-menu-command (buffer data)
  (alexandria:when-let* ((raw-id (cdr (assoc :command-id data)))
                         (id (and (realp raw-id) (round raw-id)))
                         (link (and (= id 27500) (gethash buffer *page-context-menu-links*))))
    (remhash buffer *page-context-menu-links*)
    (run-thread "page-context-menu"
      (echo "~s copied to clipboard." (copy-to-clipboard link)))))

(defmethod nyxt/renderer/cef::initialize-listeners :after ((buffer web-buffer))
  (cef:add-user-script
   (cef:web-contents buffer)
   "document.addEventListener('mouseout', event => {
      const links = 'a[href], area[href]';
      if (!event.target.closest(links) || event.relatedTarget?.closest?.(links)) return;
      window.cefQuery({request: JSON.stringify({kind: 'hover', url: ''})});
    }, true);"
   :run-at :document-start)
  (unless (panel-buffer-p buffer)
    (cef:add-user-script
     (cef:web-contents buffer)
     "(() => {
        const elementUrl = event => {
          const path = event.composedPath ? event.composedPath() : [];
          const nodes = path.length ? path : (() => {
            const list = [];
            for (let n = event.target; n; n = n.parentElement || n.getRootNode?.()?.host) list.push(n);
            return list;
          })();
          let media = '';
          for (const node of nodes) {
            if (!node || node.nodeType !== 1) continue;
            const tag = node.localName;
            if (tag === 'a' || tag === 'area') {
              const raw = typeof node.href === 'string' ? node.href : node.href?.baseVal;
              if (raw) {
                try { return new URL(raw, document.baseURI).href; } catch { return raw; }
              }
            }
            if (!media && (tag === 'img' || tag === 'video' || tag === 'audio' || tag === 'source')) {
              media = node.currentSrc
                || (node.getAttribute('src') ? node.src : '')
                || ((tag === 'video' || tag === 'audio')
                    && node.querySelector('source[src]:not([src=\"\"])')?.src)
                || '';
            }
          }
          return media;
        };
        let lastLink = null;
        const reportLink = (event, force = false) => {
          const url = event ? elementUrl(event) : '';
          if (!force && url === lastLink) return;
          lastLink = url;
          window.cefQuery?.({request: JSON.stringify({kind: 'hover', url: '!ctx:' + url})});
        };
        document.addEventListener('pointerover', e => reportLink(e), true);
        document.addEventListener('pointerdown', e => {
          if (e.button === 2) reportLink(e, true);
        }, true);
        document.addEventListener('contextmenu', e => reportLink(e, true), true);
        document.addEventListener('pointerout', e => {
          if (!e.relatedTarget) reportLink(null);
        }, true);
      })();"
     :run-at :document-start)
    ;; Fallback for `file://' views where unpacked Chromium content scripts do not run by default.
    (cef:add-user-script (cef:web-contents buffer) *audio-monitor-script* :run-at :document-start)
    (cef:add-listener buffer :context-menu
                      (lambda (view data)
                        (declare (ignore data))
                        (populate-page-context-menu view)))
    (cef:add-listener buffer :context-menu-command
                      (lambda (view data)
                        (run-page-context-menu-command view data)))))

(defun hovered-url (html)
  (when (find #\< html)
    (loop for link across (clss:select ".hovered-url-text" (plump:parse html))
          return (plump:text link))))

(defmethod ffi-print-message ((bar message-buffer) html)
  (when (and (window bar) (not (equal html "Ready.")))
    (let ((link (hovered-url html)))
      (ffi-buffer-evaluate-javascript-async
       (status-buffer (window bar))
       (format nil
         "((message, hover) => {
            const button = document.querySelector('#url button');
            if (!button) return;
            clearTimeout(button.messageTimer);
            button.toggleAttribute('data-hover', hover);
            if (message) button.dataset.message = message;
            else delete button.dataset.message;
            if (message && !hover) {
              button.messageTimer = setTimeout(() => delete button.dataset.message, 3000);
            }
          })(~a, ~:[false~;true~])"
         (cl-json:encode-json-to-string (or link (plump:decode-entities html))) link)))))

;;; Prompt

(define-configuration nyxt/mode/prompt-buffer:prompt-buffer-mode
  ((keyscheme-map
    (define-keyscheme-map "prompt-buffer-mode" (list :import %slot-value%)
      nyxt/keyscheme:cua
      '("C-n" nyxt/mode/prompt-buffer:next-suggestion
        "C-p" nyxt/mode/prompt-buffer:previous-suggestion)))))

(defparameter *prompt-tab-nav-keymap*
  (let ((map (keymaps:make-keymap "prompt-tab-nav")))
    (keymaps:define-key map
      "tab" 'nyxt/mode/prompt-buffer:next-suggestion
      "s-tab" 'nyxt/mode/prompt-buffer:previous-suggestion)
    map))

(define-configuration prompt-buffer
  ((current-keymaps-hook
    (hooks:on %slot-value% (keymaps buffer)
      ;; Keep Nyxt's default Tab completion for command and file prompts.
      (values (if (some (lambda (source)
                          (typep source '(or command-source
                                             nyxt/mode/file-manager:file-source)))
                        (prompter:sources buffer))
                  keymaps
                  (cons *prompt-tab-nav-keymap* keymaps))
              buffer)))
   (style (str:concat %slot-value% *ui-row-css*
           "body * { font-size: inherit !important; }
            #prompt, #prompt-extra, #prompt-modes, #input, .source-name,
            .suggestion-and-mark-count, .source-content, .source-content th {
              line-height: var(--row-height);
            }
            #prompt-area, #input, .source-name, .source-content th, .source-content td {
              height: var(--row-height);
            }
            #close-button button, .source-name button {
              width: var(--row-height); height: var(--row-height);
            }
            #prompt-area { gap: 4px; padding: 0 4px; }
            #input, .source-content th, .source-content td { padding: 0 4px; }
            #suggestions, .source { padding: 0; }
            .source + .source { margin-top: 0; }"
           (theme:themed-css (theme *browser*)
             `(".source-name, .source-content th" :color ,theme:heading-color)
             `(".source-content td, #selection td" :color ,(system-color :theme_bright_white))
             `("#selection td, .selected" :background-color ,theme:secondary-color))))))

;;; Tab panel

(defun tab-panel (window)
  (find-if #'nyxt/mode/buffer-listing:buffer-listing-panel-p (panel-buffers window)))

(defun set-default-tab-panel-width (window panel)
  (setf (nyxt::width panel) (round (ffi-width window) 10)))

(define-configuration window
  ((default-panels '((nyxt/mode/buffer-listing:buffer-listing-panel :left)))
   ;; Wait for the first buffer so `ffi-width' reflects the tiled window width.
   (window-set-buffer-hook
    (hooks:once-on %slot-value% (window buffer)
      (alexandria:when-let ((panel (tab-panel window)))
        (set-default-tab-panel-width window panel))))))

(defun toggle-tab-panel (window)
  (alexandria:if-let ((panel (tab-panel window)))
    (progn
      (setf (visible-p panel) (not (visible-p panel)))
      (nyxt::apply-panel-geometry panel))
    (set-default-tab-panel-width
     window (nyxt/mode/buffer-listing:add-buffer-listing-panel window))))

(defmethod format-status-buttons :before ((status status-buffer))
  (spinneret:with-html
    (:nbutton :buffer status :callback-id "toggle-tabs" :id "toggle-tabs"
              :title "Toggle tabs" :text "◧"
              `(toggle-tab-panel (window ,status)))))

;; Cache each buffer's PNG so tab switches don't fetch the icon again.
(defvar *tab-icons* (make-hash-table :weakness :key :synchronized t))

(defparameter *audio-playing-svg*
  "<svg viewBox=\"0 0 16 16\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\" aria-hidden=\"true\"><path d=\"M2.5 6h2.8l3.2-2.7v9.4L5.3 10H2.5z\" fill=\"currentColor\" stroke=\"none\"/><path d=\"M11 5.6a3.4 3.4 0 0 1 0 4.8\"/><path d=\"M13 3.7a6 6 0 0 1 0 8.6\"/></svg>")

(defparameter *audio-muted-svg*
  "<svg viewBox=\"0 0 16 16\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\" aria-hidden=\"true\"><path d=\"M2.5 6h2.8l3.2-2.7v9.4L5.3 10H2.5z\" fill=\"currentColor\" stroke=\"none\"/><path d=\"M10.8 5.8l3.4 4.4M14.2 5.8l-3.4 4.4\"/></svg>")

(defun tab-audio-playing-p (buffer)
  (let ((frames (gethash buffer *tab-audio-frames*)))
    (and frames (plusp (hash-table-count frames)))))

(defun tab-muted-p (buffer)
  (not (null (gethash buffer *tab-muted*))))

(defun tab-audio-state (buffer)
  (cond
    ((tab-muted-p buffer) :muted)
    ((tab-audio-playing-p buffer) :playing)))

(defun fetch-tab-icon (page)
  (let ((src (ffi-buffer-evaluate-javascript
              page
              "(async () => {
                 const icon = document.querySelector('link[rel~=icon i][href]:not([href=\"\"])');
                 for (const src of new Set([icon?.href, location.origin + '/favicon.ico'])) {
                   if (!/^(https?:|data:image|blob:)/i.test(src)) continue;
                   const image = new Image();
                   image.crossOrigin = 'anonymous';
                   image.referrerPolicy = 'no-referrer';
                   image.src = src;
                   try {
                     await image.decode();
                     const canvas = document.createElement('canvas');
                     canvas.width = canvas.height = 32;
                     canvas.getContext('2d').drawImage(image, 0, 0, 32, 32);
                     return canvas.toDataURL();
                   } catch {}
                 }
                 return null;
               })()")))
    (when (and (stringp src) (uiop:string-prefix-p "data:image/png;base64," src))
      src)))

(defun refresh-tab-panels ()
  (bt:with-lock-held (*tab-panel-refresh-lock*)
    (dolist (window (window-list))
      (alexandria:when-let* ((panel (tab-panel window))
                             (mode (find-mode panel 'nyxt/mode/buffer-listing:buffer-listing-mode)))
        (nyxt/mode/buffer-listing::render-buffers mode))
      (alexandria:when-let ((status (status-buffer window)))
        (when (show-tabs-p status)
          (nyxt::update-status-tabs status))))))

;; Use `:before' and `buffer-loaded-hook' so Nyxt 5.3's `:after' snapshot methods stay intact.
(defmethod on-signal-load-started :before ((page web-buffer) url)
  (declare (ignore url))
  (remhash page *tab-icons*)
  (remhash page *page-context-links*)
  (remhash page *page-context-menu-links*)
  (when (bt:with-lock-held (*tab-audio-lock*)
          (let ((prev (tab-audio-state page)))
            (remhash page *tab-audio-frames*)
            (not (eq prev (tab-audio-state page)))))
    (run-thread "tab-audio-refresh" (refresh-tab-panels))))

(defun update-tab-audio (buffer payload)
  (let* ((sep (position #\: payload))
         (state (and sep (subseq payload 0 sep)))
         (frame-id (and sep (subseq payload (1+ sep)))))
    (when (and frame-id (plusp (length frame-id))
               (or (string= state "1") (string= state "0")))
      (when (bt:with-lock-held (*tab-audio-lock*)
              (unless (dead-buffer-p buffer)
                (let ((prev (tab-audio-state buffer)))
                  (if (string= state "1")
                      (let ((frames (or (gethash buffer *tab-audio-frames*)
                                        (setf (gethash buffer *tab-audio-frames*)
                                              (make-hash-table :test #'equal :synchronized t)))))
                        (setf (gethash frame-id frames) t))
                      (alexandria:when-let ((frames (gethash buffer *tab-audio-frames*)))
                        (remhash frame-id frames)
                        (when (zerop (hash-table-count frames))
                          (remhash buffer *tab-audio-frames*))))
                  (not (eq prev (tab-audio-state buffer))))))
        (run-thread "tab-audio-refresh" (refresh-tab-panels))))))

(defmethod (setf ffi-buffer-sound-enabled-p) :after (value (buffer web-buffer))
  (when (and (not (panel-buffer-p buffer)) (cef:web-contents buffer))
    (when (bt:with-lock-held (*tab-audio-lock*)
            (let ((prev (tab-audio-state buffer)))
              (if value
                  (remhash buffer *tab-muted*)
                  (setf (gethash buffer *tab-muted*) t))
              (not (eq prev (tab-audio-state buffer)))))
      (run-thread "tab-mute-refresh" (refresh-tab-panels)))))

(defun toggle-tab-mute (buffer)
  (when (and (not (dead-buffer-p buffer)) (cef:web-contents buffer))
    (if (tab-muted-p buffer)
        (if (find-mode buffer 'nyxt/mode/no-sound:no-sound-mode)
            (disable-modes* 'nyxt/mode/no-sound:no-sound-mode buffer)
            (setf (ffi-buffer-sound-enabled-p buffer) t))
        (setf (ffi-buffer-sound-enabled-p buffer) nil))))

(defun update-tab-icon (page)
  (let ((url (url page)))
    (when (and (not (panel-buffer-p page))
               (not (dead-buffer-p page))
               (typep url 'quri:uri)
               (member (quri:uri-scheme url) '("http" "https") :test #'equal))
      (alexandria:when-let ((src (fetch-tab-icon page)))
        (let ((current-url (url page)))
          (when (and (not (dead-buffer-p page))
                     (typep current-url 'quri:uri)
                     (quri:uri-equal url current-url))
            (setf (gethash page *tab-icons*) src)
            (refresh-tab-panels)))))))

(define-configuration web-buffer
  ((buffer-loaded-hook (hooks:add-hook %slot-value% 'update-tab-icon))))

(defmethod enable :after ((mode nyxt/mode/buffer-listing:buffer-listing-mode) &key)
  (when (nyxt/mode/buffer-listing:buffer-listing-panel-p (buffer mode))
    (let* ((listing (nyxt/mode/buffer-listing::listing mode))
           (key (user-interface:item-key listing))
           (row (user-interface:template listing)))
      (setf (user-interface:item-key listing)
            (lambda (page)
              (list* (gethash page *tab-icons*)
                     (tab-audio-state page)
                     (funcall key page)))
            (user-interface:template listing)
            (lambda (page)
              (let ((li (funcall row page)))
                (setf (user-interface:attributes li)
                      (list* :data-buffer-id (id page) (user-interface:attributes li)))
                (alexandria:when-let ((src (gethash page *tab-icons*)))
                  (push (make-instance 'user-interface:element :tag :img
                                       :attributes (list :src src :alt "" :draggable "false"))
                        (user-interface:children (first (user-interface:children li)))))
                (alexandria:when-let ((audio-state (tab-audio-state page)))
                  (let* ((muted-p (eq audio-state :muted))
                         (label (if muted-p "Unmute tab" "Mute tab")))
                    (push (make-instance
                           'user-interface:element
                           :tag :button
                           :html-class (if muted-p "audio muted" "audio playing")
                           :title label
                           :action (format nil "fetch('~a', {mode: 'no-cors'});"
                                           (quri:render-uri
                                            (lisp-url :buffer (buffer mode)
                                                      :id (format nil "toggle-mute-~d" (id page))
                                                      :callback (lambda () (toggle-tab-mute page)))))
                           :attributes (list :type "button" :aria-label label)
                           :raw (if muted-p *audio-muted-svg* *audio-playing-svg*))
                          (user-interface:children li))))
                li)))
      (nyxt/mode/buffer-listing::render-buffers mode))))

(defmethod style :around ((panel nyxt/mode/buffer-listing:buffer-listing-panel))
  (str:concat (call-next-method) *ui-row-css*
   "body { padding: 0; --grip-width: 4px; }
    body #nyxt-panel-header, ul.list a span:last-child, ul.list > li::after {
      display: none !important;
    }
    body ul.list button.close { display: none; }
    body ul.list button.audio {
      position: absolute; z-index: 1; top: 0; left: var(--grip-width);
      display: flex; align-items: center; justify-content: center;
      width: 16px; height: var(--row-height); margin: 0; padding: 0; border: none;
      appearance: none; background-color: transparent; cursor: pointer;
    }
    body ul.list button.audio svg { width: 16px; height: 16px; display: block; }
    @media (min-width: 80px) {
      body ul.list button.close {
        display: flex; top: 0; right: var(--grip-width);
        width: var(--row-height); height: var(--row-height);
        font: inherit;
      }
      body ul.list > li:hover > a,
      body ul.list > li:has(> button.close:focus-visible) > a {
        padding-right: calc(var(--grip-width) + var(--row-height));
      }
    }
    body #nyxt-panel-content { inset: 0; padding-top: 0; overflow-x: hidden; scrollbar-width: none; }
    body #nyxt-panel-content::-webkit-scrollbar { display: none; }
    body #nyxt-panel-content > :not(style) { margin-top: 0; }
    #nyxt-panel-content ul.list { margin: 0; }
    ul.list > li, ul.list > li > a, ul.list a span:first-of-type {
      height: var(--row-height);
    }
    body ul.list a span:first-of-type { flex: 1; min-width: 0; font: inherit; text-overflow: clip; }
    body ul.list > li > a {
      display: flex; align-items: center; gap: 4px; overflow: hidden;
      padding: 0 var(--grip-width); user-select: none;
    }
    body ul.list > li:has(> button.audio) > a {
      padding-left: calc(var(--grip-width) + 20px);
    }
    ul.list a img { width: 16px; height: 16px; flex: none; object-fit: contain; }
    #tab-resizer {
      position: fixed; inset: 0 0 0 auto; width: var(--grip-width); z-index: 2;
      cursor: col-resize; touch-action: none; user-select: none;
    }
    #tab-resizer.right-panel { inset: 0 auto 0 0; }"
   (theme:themed-css (theme *browser*)
     `("body ul.list > li > a" :color ,(system-color :theme_bright_dark))
     `("body ul.list > li.current > a, body ul.list > li:hover > a"
       :background-color ,theme:secondary-color :color ,theme:on-secondary-color
       :backdrop-filter "none" :-webkit-backdrop-filter "none")
     `("body ul.list button.audio.playing" :color ,theme:action-color)
     `("body ul.list button.audio.muted" :color ,theme:warning-color)
     `("body ul.list button.audio:hover" :background-color ,theme:background-color)
     `("body ul.list button.audio:focus-visible"
       :outline ,(str:concat "2px solid " theme:primary-color) :outline-offset "-2px")
     `("#tab-resizer:hover, #tab-resizer:active" :background ,theme:primary-color))))

(defun position-tab-resizer (panel)
  (ffi-buffer-evaluate-javascript-async
   panel
   (format nil "document.getElementById('tab-resizer')?.classList.toggle('right-panel', ~:[false~;true~])"
           (eq (side panel) :right))))

(defmethod ffi-add-panel-buffer :after
    ((window window) (panel nyxt/mode/buffer-listing:buffer-listing-panel) side width)
  (declare (ignore side width))
  (position-tab-resizer panel))

(defmethod (setf nyxt::width) :around
    (value (panel nyxt/mode/buffer-listing:buffer-listing-panel))
  ;; 4px padding on each side + 16px favicon; keep Nyxt's upper bound.
  (let ((width (max 24 (min value (nyxt::clamp-panel-width panel value)))))
    (setf (slot-value panel 'nyxt::width) width)
    (when (and (visible-p panel) (window panel))
      (nyxt::apply-panel-geometry panel))
    width))

(defun resize-tab-panel (panel)
  (let ((width (ffi-buffer-evaluate-javascript panel "document.getElementById('tab-resizer')?.width")))
    (when (integerp width)
      (setf (nyxt::width panel) width))))

(defvar *tab-context-ids* (make-hash-table :weakness :key :synchronized t))
(defvar *tab-context-menus* (make-hash-table :weakness :key :synchronized t))

;; cl-cef omits DOM targets from `:context-menu', so the panel relays tab IDs via `:hover'.
(defmethod cef:add-listener :around
    ((panel nyxt/mode/buffer-listing:buffer-listing-panel) (event (eql :hover)) callback &key once-p)
  (call-next-method panel event
                    (lambda (view data)
                      (let ((url (cdr (assoc :url data))))
                        (if (and (stringp url) (uiop:string-prefix-p "tab:" url))
                            (setf (gethash view *tab-context-ids*)
                                  (parse-integer url :start 4 :junk-allowed t))
                            (funcall callback view data))))
                    :once-p once-p))

(defun delete-tab-buffers (keep buffers &optional preferred-window)
  (let ((targets (remove-if #'dead-buffer-p buffers)))
    (when targets
      ;; Switch away from closing tabs and delete unshown ones first so lazy tabs stay unloaded.
      (when (and keep (not (dead-buffer-p keep)) (null (window keep)))
        (let ((windows (window-list)))
          (alexandria:when-let
              ((win (or (and (member preferred-window windows)
                             (member (buffer preferred-window) targets)
                             preferred-window)
                        (find-if (lambda (w) (member (buffer w) targets)) windows))))
            (ffi-window-set-buffer win keep))))
      (dolist (buf (append (remove-if #'window targets)
                           (remove-if-not #'window targets)))
        (unless (dead-buffer-p buf)
          (ffi-buffer-delete buf))))))

(defun populate-tab-context-menu (panel)
  (remhash panel *tab-context-menus*)
  (alexandria:when-let* ((id (and *browser* (gethash panel *tab-context-ids*)))
                         (tabs (reverse (buffer-list)))
                         (target (find id tabs :key #'id)))
    ;; Stay inside CEF's 26500..28500 user ID range without colliding with Nyxt's 26500+ IDs.
    (let ((next-id 27500)
          (actions nil))
      (flet ((add (label action)
               (cef:menu-add-item next-id label)
               (push (cons next-id action) actions)
               (incf next-id)))
        (when (plusp (hash-table-count nyxt/renderer/cef::*context-menu-commands-by-id*))
          (cef:menu-add-separator))
        (when (cef:web-contents target)
          (add (if (tab-muted-p target) "Unmute Tab" "Mute Tab") :toggle-mute))
        (add "Close Tab" :close)
        (when (cdr (member target tabs))
          (add "Close Tabs Below" :close-below))
        (when (cdr tabs)
          (add "Close Other Tabs" :close-other)))
      (setf (gethash panel *tab-context-menus*) (cons target actions)))))

(defun run-tab-context-menu-command (panel data)
  (alexandria:when-let* ((raw-id (cdr (assoc :command-id data)))
                         (id (and (realp raw-id) (round raw-id)))
                         (menu (gethash panel *tab-context-menus*))
                         (action (cdr (assoc id (cdr menu)))))
    (remhash panel *tab-context-menus*)
    (let ((target (car menu)))
      (run-thread "tab-context-menu"
        (unless (dead-buffer-p target)
          (ecase action
            (:toggle-mute (toggle-tab-mute target))
            (:close (ffi-buffer-delete target))
            (:close-below
             (delete-tab-buffers target (cdr (member target (reverse (buffer-list)))) (window panel)))
            (:close-other
             (delete-tab-buffers target (remove target (buffer-list)) (window panel)))))))))

(defmethod nyxt/renderer/cef::initialize-listeners :after
    ((panel nyxt/mode/buffer-listing:buffer-listing-panel))
  (cef:add-listener panel :context-menu
                    (lambda (view data)
                      (declare (ignore data))
                      (populate-tab-context-menu view)))
  (cef:add-listener panel :context-menu-command
                    (lambda (view data)
                      (run-tab-context-menu-command view data))))

(defmethod on-signal-load-finished :after
    ((panel nyxt/mode/buffer-listing:buffer-listing-panel) url title)
  (declare (ignore title))
  (when (equal (quri:uri-scheme url) "nyxt")
    (remhash panel *tab-context-ids*)
    (ffi-buffer-evaluate-javascript-async
     panel
     (format nil
      "(() => {
         const grip = document.createElement('div');
         grip.id = 'tab-resizer';
         document.body.append(grip);
         const distance = e => grip.classList.contains('right-panel')
           ? innerWidth - e.clientX : e.clientX;
         let offset, timer;
         grip.onpointerdown = e => {
           if (e.button !== 0) return;
           grip.setPointerCapture(e.pointerId);
           offset = innerWidth - distance(e);
         };
         grip.onpointermove = e => {
           if (!grip.hasPointerCapture(e.pointerId)) return;
           grip.width = Math.round(distance(e) + offset);
           timer ??= setTimeout(() => {
             timer = null;
             fetch('~a', {mode: 'no-cors'});
           }, 32);
         };
         document.addEventListener('dblclick', e => {
           if (e.target.closest?.('button.close, button.audio')) return;
           e.target.closest?.('ul.list > li')?.querySelector('button.close')?.click();
         });
         let lastTab = null;
         const reportTab = (target, force = false) => {
           const node = target?.closest ? target : target?.parentElement;
           const id = node?.closest?.('ul.list > li')?.dataset.bufferId || '';
           if (!force && id === lastTab) return;
           lastTab = id;
           window.cefQuery?.({request: JSON.stringify({kind: 'hover', url: 'tab:' + id})});
         };
         document.addEventListener('pointerover', e => reportTab(e.target), true);
         document.addEventListener('pointerdown', e => {
           if (e.button === 2) reportTab(e.target, true);
         }, true);
         document.addEventListener('contextmenu', e => reportTab(e.target, true), true);
         document.documentElement.addEventListener('mouseleave', () => reportTab(null));
       })()"
      (quri:render-uri
       (lisp-url :buffer panel :id "resize-tabs"
                 :callback (lambda () (resize-tab-panel panel))))))
    (position-tab-resizer panel)))

;;; Session

(define-command-global make-window-with-current-buffer (buffer)
  "Move BUFFER to a new window."
  (make-window buffer))

;; A buffer can only appear in one window, so only unshown buffers can be reused.
(defmethod make-window :around (&optional buffer)
  (call-next-method
   (or buffer
       (first (sort (remove-if #'nosave-buffer-p
                               (set-difference (buffer-list) (mapcar #'buffer (window-list))))
                    #'local-time:timestamp>
                    :key #'last-access)))))

(defparameter *session-file* (uiop:xdg-data-home "nyxt/session.sexp"))
(defvar *session-lock* (bt:make-lock "nyxt-session"))
(defvar *session-ready-p* nil)
(defvar *lazy-restore-p* nil)
(defvar *lazy-buffers* (make-hash-table :weakness :key :synchronized t))
(defvar *last-active-buffer* nil)

(defun save-session (&key exiting-p)
  (bt:with-lock-held (*session-lock*)
    (when (and *browser* *session-ready-p*)
      (let* ((active (or (alexandria:when-let ((win (or (current-window t)
                                                        (first (window-list)))))
                           (buffer win))
                         *last-active-buffer*))
             (default-url (url (default-new-buffer-url *browser*)))
             ;; `buffer-list' is newest-first; save oldest-first so restore preserves tab order.
             (entries
               (loop for buf in (reverse (buffer-list))
                     for uri = (url buf)
                     when (and (web-buffer-p buf)
                               (not (panel-buffer-p buf))
                               (not (nosave-buffer-p buf))
                               (not (dead-buffer-p buf))
                               (typep uri 'quri:uri)
                               (not (quri:uri-equal uri default-url))
                               (member (quri:uri-scheme uri) '("http" "https" "file") :test #'equal))
                       collect (list :url (quri:render-uri uri)
                                     :title (title buf)
                                     :active (eq buf active))))
             (tmp (make-pathname :type "tmp" :defaults *session-file*)))
        (ensure-directories-exist *session-file*)
        (with-open-file (out tmp
                             :direction :output
                             :if-exists :supersede
                             :if-does-not-exist :create
                             :external-format :utf-8)
          (with-standard-io-syntax
            ;; Avoid SBCL's #A(... BASE-CHAR . "...") array notation for `quri:render-uri'.
            (let ((*print-readably* nil))
              (prin1 entries out))))
        (uiop:rename-file-overwriting-target tmp *session-file*)
        (when exiting-p
          (setf *session-ready-p* nil))))))

(defun maybe-save-session ()
  (unless *quitting-nyxt-p*
    (save-session)))

(defun save-session-on-load (buffer)
  (unless (or (panel-buffer-p buffer) (nosave-buffer-p buffer))
    (maybe-save-session)))

(defun save-session-on-exit ()
  (save-session :exiting-p t))

;; `ffi-window-delete' removes the last window before calling `quit', leaving `current-window' nil in `before-exit-hook'.
(defun remember-window-buffer (window)
  (let ((buf (buffer window)))
    (unless (nosave-buffer-p buf)
      (setf *last-active-buffer* buf))))

(defun initialize-lazy-buffer (buffer)
  (when (and (not (dead-buffer-p buffer))
             (remhash buffer *lazy-buffers*))
    (prog1 (ffi-buffer-initialize-foreign-object buffer)
      (when (find-mode buffer 'nyxt/mode/no-sound:no-sound-mode)
        (setf (ffi-buffer-sound-enabled-p buffer) nil)))))

;; CEF's `ffi-buffer-initialize-foreign-object' loads the buffer URL on view creation.
(defmethod ffi-buffer-initialize-foreign-object :around ((buffer web-buffer))
  (if *lazy-restore-p*
      buffer
      (call-next-method)))

(defun restore-session (browser)
  (when (uiop:file-exists-p *session-file*)
    (let ((entries (ignore-errors
                     (with-open-file (in *session-file* :external-format :utf-8)
                       (with-standard-io-syntax
                         (let ((*read-eval* nil))
                           (read in nil nil)))))))
      (when (alexandria:proper-list-p entries)
        (let* ((bufs (buffer-list))
               ;; CEF canonicalizes `nyxt://new' to `nyxt://new/', so `quri:uri=' does not match.
               (initial (when (and bufs
                                   (null (cdr bufs))
                                   (typep (url (first bufs)) 'quri:uri)
                                   (or (url-empty-p (url (first bufs)))
                                       (quri:uri-equal (url (first bufs))
                                                       (url (default-new-buffer-url browser)))))
                          (first bufs)))
               (active nil)
               (last-restored nil))
          (dolist (entry entries)
            (when (and (consp entry) (alexandria:proper-list-p entry) (evenp (length entry)))
              (let ((uri (getf entry :url)))
                (when (stringp uri)
                  (alexandria:when-let
                      ((buf (let ((*lazy-restore-p* t))
                              (ignore-errors
                                (make-buffer :url uri
                                             :title (let ((title (getf entry :title)))
                                                      (if (stringp title) title ""))
                                             :load-url-p nil)))))
                    (setf (gethash buf *lazy-buffers*) t
                          last-restored buf)
                    (when (getf entry :active)
                      (setf active buf)))))))
          (when (and initial last-restored)
            (let ((win (or (window initial) (current-window t) (first (window-list))))
                  (target (or active last-restored)))
              (if win
                  (ffi-window-set-buffer win target)
                  (set-current-buffer target)))
            (ffi-buffer-delete initial))))))
  (setf *session-ready-p* t)
  (save-session))

(defmethod ffi-window-set-buffer :before
    ((window window) (buffer web-buffer) &key &allow-other-keys)
  (declare (ignore window))
  (initialize-lazy-buffer buffer))

(defmethod ffi-window-set-buffer :after
    ((window window) (buffer web-buffer) &key &allow-other-keys)
  (declare (ignore window))
  (unless (nosave-buffer-p buffer)
    (maybe-save-session)))

(defmethod ffi-buffer-load :before ((buffer web-buffer) url)
  (declare (ignore url))
  (initialize-lazy-buffer buffer))

(defmethod ffi-buffer-reload :around ((buffer web-buffer))
  (if (initialize-lazy-buffer buffer)
      buffer
      (call-next-method)))

(defmethod ffi-buffer-delete :after ((buffer web-buffer))
  (remhash buffer *lazy-buffers*)
  (bt:with-lock-held (*tab-audio-lock*)
    (remhash buffer *tab-audio-frames*)
    (remhash buffer *tab-muted*))
  (when *browser*
    (let ((mute-key (format nil "toggle-mute-~d" (id buffer))))
      (dolist (window (window-list))
        (alexandria:when-let* ((panel (tab-panel window))
                               (callbacks (nyxt::lisp-url-callbacks panel)))
          (serapeum:synchronized (callbacks)
            (remhash mute-key callbacks))))))
  (when (eq buffer *last-active-buffer*)
    (setf *last-active-buffer* nil))
  (unless (or (panel-buffer-p buffer) (nosave-buffer-p buffer))
    (maybe-save-session)))

(define-configuration window
  ((window-delete-hook (hooks:add-hook %slot-value% 'remember-window-buffer))))

(define-configuration web-buffer
  ((buffer-loaded-hook (hooks:add-hook %slot-value% 'save-session-on-load))))

(define-configuration browser
  ((before-exit-hook (hooks:add-hook %slot-value% 'save-session-on-exit))
   (after-startup-hook (hooks:add-hook %slot-value% 'restore-session))))

;;; Tab reorder

(defvar *buffer-order* (make-hash-table :weakness :key :synchronized t))
(defvar *base-buffer-list* #'buffer-list)
(defvar *reorder-lock* (bt:make-lock "nyxt-reorder"))
(defvar *reorder-active-p* nil)

;; `nyxt' is package-locked; `buffer-list' drives tab order across panels, switching, and sessions.
(sb-ext:without-package-locks
  (setf (fdefinition 'buffer-list)
        (lambda ()
          (let ((buffers (funcall *base-buffer-list*))
                (order *buffer-order*))
            (if (plusp (hash-table-count order))
                (stable-sort (copy-list buffers)
                             (lambda (a b)
                               (let ((ra (gethash a order))
                                     (rb (gethash b order)))
                                 (cond
                                   ((and ra rb) (> ra rb))
                                   ((and (null ra) (null rb)) (> (id a) (id b)))
                                   (t (null ra))))))
                buffers)))))

(defun whitespace-char-p (char)
  (member char '(#\Space #\Tab #\Return)))

(defun char-display-width (char)
  (let ((code (char-code char)))
    (if (or (<= #x1100 code #x115F)
            (<= #x2E80 code #x303E)
            (<= #x3041 code #x33FF)
            (<= #x3400 code #x4DBF)
            (<= #x4E00 code #xA4CF)
            (<= #xAC00 code #xD7A3)
            (<= #xF900 code #xFAFF)
            (<= #xFE10 code #xFE6F)
            (<= #xFF00 code #xFF60)
            (<= #xFFE0 code #xFFE6)
            (<= #x1F300 code #x1FAFF)
            (<= #x20000 code #x2FFFD)
            (<= #x30000 code #x3FFFD))
        2
        1)))

(defun fit-display-width (text width)
  (let ((clean (str:collapse-whitespaces (str:trim (or text ""))))
        (total 0))
    (loop for ch across clean do (incf total (char-display-width ch)))
    (if (<= total width)
        (str:concat clean (make-string (- width total) :initial-element #\Space))
        (let ((used 0))
          (with-output-to-string (out)
            (loop for ch across clean
                  for w = (char-display-width ch)
                  while (<= (+ used w) (1- width))
                  do (write-char ch out)
                     (incf used w))
            (write-char #\Horizontal_Ellipsis out)
            (incf used)
            (when (< used width)
              (write-string (make-string (- width used) :initial-element #\Space) out)))))))

(defun reorder-buffer-url-string (buffer)
  (let* ((uri (url buffer))
         (raw (if (typep uri 'quri:uri)
                  (quri:render-uri uri)
                  (if uri (princ-to-string uri) ""))))
    (if (str:emptyp raw)
        "about:blank"
        (with-output-to-string (out)
          (loop for ch across raw
                do (case ch
                     (#\Space (write-string "%20" out))
                     (#\Tab (write-string "%09" out))
                     (#\Return (write-string "%0D" out))
                     (#\Newline (write-string "%0A" out))
                     (otherwise (write-char ch out))))))))

(defun format-reorder-lines (tabs active snapshot)
  (let ((id-width (1+ (reduce #'max tabs
                              :key (lambda (buf) (length (princ-to-string (id buf))))
                              :initial-value 1))))
    (with-output-to-string (out)
      (format out "# Reorder, delete, or edit URLs; add a URL line to open a tab. :wq apply, :cq cancel.~%")
      (dolist (buf tabs)
        (let ((id-col (format nil "~d~:[~;*~]" (id buf) (eq buf active))))
          (format out "~va  ~a  ~a~%"
                  id-width id-col
                  (fit-display-width (title buf) 36)
                  (cdr (gethash (id buf) snapshot))))))))

(defun parse-buffer-id-token (token)
  (let ((digits (if (and (> (length token) 1)
                         (char= (char token (1- (length token))) #\*))
                    (subseq token 0 (1- (length token)))
                    token)))
    (when (and (plusp (length digits))
               (every #'digit-char-p digits))
      (parse-integer digits))))

(defun parse-reorder-url (raw)
  (let ((trimmed (str:trim raw)))
    (when (plusp (length trimmed))
      (let ((uri (ignore-errors (url trimmed))))
        (cond
          ((and (not (uiop:string-prefix-p "//" trimmed))
                (or (uiop:string-prefix-p "/" trimmed)
                    (uiop:string-prefix-p "~/" trimmed)))
           (quri:make-uri-file
            :path (expand-home-path (or (and uri (quri:uri-path uri)) trimmed))
            :query (and uri (quri:uri-query uri))
            :fragment (and uri (quri:uri-fragment uri))))
          ((and uri (quri:uri-scheme uri)
                (valid-url-p trimmed :check-tld-p nil))
           uri)
          ((not (search "://" trimmed))
           (let* ((https (str:concat "https://" trimmed))
                  (https-uri (and (valid-url-p https)
                                  (ignore-errors (url https)))))
             (when (and https-uri (null (quri:uri-userinfo https-uri)))
               https-uri))))))))

(defun parse-reorder-text (text snapshot)
  (let ((actions nil)
        (seen-ids (make-hash-table)))
    (flet ((parse-url-or-abort (raw line-no)
             (or (parse-reorder-url raw)
                 (return-from parse-reorder-text
                   (values nil (format nil "Line ~d: invalid URL ~s." line-no raw))))))
      (loop for raw-line in (str:lines text)
            for line-no from 1
            for line = (str:trim raw-line)
            unless (or (str:emptyp line) (char= (char line 0) #\#))
              do (let* ((sep (position-if #'whitespace-char-p line))
                        (tok1 (if sep (subseq line 0 sep) line))
                        (rest (if sep (str:trim (subseq line sep)) ""))
                        (id (parse-buffer-id-token tok1)))
                   (cond
                     (id
                      (let ((entry (gethash id snapshot)))
                        (unless entry
                          (return-from parse-reorder-text
                            (values nil (format nil "Line ~d: unknown buffer ID ~d." line-no id))))
                        (when (str:emptyp rest)
                          (return-from parse-reorder-text
                            (values nil (format nil "Line ~d: missing URL for buffer ~d." line-no id))))
                        (let* ((last-ws (position-if #'whitespace-char-p rest :from-end t))
                               (url-str (if last-ws (subseq rest (1+ last-ws)) rest)))
                          (if (gethash id seen-ids)
                              (push (list :open (parse-url-or-abort url-str line-no)) actions)
                              (progn
                                (setf (gethash id seen-ids) t)
                                (push (list :keep (car entry)
                                            (unless (string= url-str (cdr entry))
                                              (parse-url-or-abort url-str line-no)))
                                      actions))))))
                     ((not (str:emptyp rest))
                      (return-from parse-reorder-text
                        (values nil (format nil "Line ~d: invalid buffer ID ~s." line-no tok1))))
                     (t
                      (push (list :open (parse-url-or-abort tok1 line-no)) actions))))))
    (if actions
        (values (nreverse actions) nil)
        (values nil "Tab reorder canceled: buffer list is empty."))))

(defun apply-reorder-actions (actions snapshot window)
  (let ((kept (make-hash-table))
        (ordered nil)
        (edited 0)
        (opened 0))
    (dolist (action actions)
      (ecase (first action)
        (:keep
         (destructuring-bind (kind buf new-uri) action
           (declare (ignore kind))
           (unless (dead-buffer-p buf)
             (setf (gethash buf kept) t)
             (push buf ordered)
             (when new-uri
               (incf edited)
               (if (gethash buf *lazy-buffers*)
                   (progn
                     (remhash buf *tab-icons*)
                     (setf (url buf) new-uri
                           (title buf) ""))
                   (ffi-buffer-load buf new-uri))))))
        (:open
         (alexandria:when-let ((buf (ignore-errors (make-buffer :url (second action)))))
           (incf opened)
           (push buf ordered)))))
    (setf ordered (nreverse ordered))
    (unless ordered
      (echo "Tab reorder canceled: no live buffers remain.")
      (return-from apply-reorder-actions))
    (let ((to-delete nil)
          (new-order (make-hash-table :weakness :key :synchronized t)))
      (maphash (lambda (id entry)
                 (declare (ignore id))
                 (let ((buf (car entry)))
                   (unless (or (dead-buffer-p buf) (gethash buf kept))
                     (push buf to-delete))))
               snapshot)
      (loop for buf in ordered
            for rank from 1
            do (setf (gethash buf new-order) rank))
      (setf *buffer-order* new-order)
      (delete-tab-buffers (or (find-if-not #'window ordered) (first ordered))
                          to-delete window)
      (refresh-tab-panels)
      (maybe-save-session)
      (echo "Tabs updated (~d kept, ~d opened, ~d edited, ~d closed)."
            (hash-table-count kept) opened edited (length to-delete)))))

(define-command-global reorder-buffers ()
  "Edit buffers in Neovim to reorder, close, open, or change URLs."
  (let* ((tabs (reverse (buffer-list)))
         (window (current-window))
         (active (and window (buffer window))))
    (unless tabs
      (echo "No buffers to reorder.")
      (return-from reorder-buffers))
    (let ((snapshot (make-hash-table))
          (active-line (alexandria:when-let ((pos (position active tabs)))
                         (+ pos 2))))
      (dolist (buf tabs)
        (setf (gethash (id buf) snapshot)
              (cons buf (reorder-buffer-url-string buf))))
      (let ((initial (format-reorder-lines tabs active snapshot)))
        (unless (bt:with-lock-held (*reorder-lock*)
                  (unless *reorder-active-p*
                    (setf *reorder-active-p* t)))
          (echo "Tab reorder already in progress.")
          (return-from reorder-buffers))
        (run-thread "reorder-buffers"
          (unwind-protect
               (handler-case
                   (uiop:with-temporary-file (:stream out :pathname path
                                              :prefix "nyxt-tabs-" :type "tabs"
                                              :external-format :utf-8)
                     (write-string initial out)
                     :close-stream
                     (let ((exit-code
                             (nth-value 2
                               (uiop:run-program
                                (append (list "footclient" "-a" "lick-foot" "--"
                                              "nvim" "-n" "-c" "setlocal nowrap")
                                        (when active-line
                                          (list (format nil "+~d" active-line) "-c" "normal! zz"))
                                        (list "--" (uiop:native-namestring path)))
                                :ignore-error-status t))))
                       (if (not (eql exit-code 0))
                           (echo "Tab reorder canceled.")
                           (let ((edited (uiop:read-file-string path :external-format :utf-8)))
                             (unless (string= edited initial)
                               (multiple-value-bind (actions err)
                                   (parse-reorder-text edited snapshot)
                                 (if err
                                     (echo "~a" err)
                                     (apply-reorder-actions actions snapshot window))))))))
                 (error (e)
                   (echo "Tab reorder failed: ~a" e)))
            (bt:with-lock-held (*reorder-lock*)
              (setf *reorder-active-p* nil))))))))
