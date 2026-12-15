;;; Browser

(when (uiop:getenv "WAYLAND_DISPLAY")
  (setf (uiop:getenv "DISPLAY") ""))

(defmethod initialize-instance :after ((interface cef:interface) &key)
  (push "--password-store=basic" (cef:launch-options interface))
  (when (uiop:getenv "WAYLAND_DISPLAY")
    (push "--ozone-platform=wayland" (cef:launch-options interface))))

(define-configuration browser
  ((search-engines
    (cons (make-instance 'search-engine
                         :name "Google"
                         :shortcut "g"
                         :control-url "https://www.google.com/search?q=~a")
          %slot-value%))
   (external-editor-program "footclient -a lick-foot -- nvim +let&l:wrap=1 --")))

;;; Theme

(defparameter *system-palette*
  (let ((cl-json:*json-identifier-name-to-lisp* #'string-upcase))
    (cl-json:decode-json-from-string
     (uiop:read-file-string (merge-pathnames "../../palette.json" *load-truename*)))))

(defun system-color (key)
  (str:concat "#" (or (cdr (assoc key *system-palette*))
                      (error "Unknown palette color ~a" key))))

(define-configuration browser
  ((theme
    (make-instance 'theme:theme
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

(defparameter *ui-row-height* 20)

(defparameter *ui-font-css*
  (format nil
    "body {
       --row-height: ~dpx;
       font-family: 'Noto Sans', 'Noto Sans CJK SC', 'Noto Sans CJK TC',
                    'Noto Sans CJK JP', 'Noto Sans CJK KR', 'Symbols Nerd Font Mono',
                    'Noto Color Emoji', sans-serif;
       font-size: 14pt;
       line-height: var(--row-height);
     }" *ui-row-height*))

(define-configuration buffer
  ((style (str:concat %slot-value%
                      "*, *::before, *::after { border-radius: 0 !important; }"))))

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

(defmethod ffi-buffer-set-insets :around ((status status-buffer) &key &allow-other-keys)
  (call-next-method status))

(defmethod ffi-buffer-set-insets :around ((prompt prompt-buffer) &key &allow-other-keys)
  (call-next-method prompt))

(defmethod ffi-buffer-set-insets :around
    ((panel nyxt/mode/buffer-listing:buffer-listing-panel) &key &allow-other-keys)
  (call-next-method panel))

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

;;; Status bar

(defmethod format-status-url :around ((status status-buffer))
  (let* ((page (buffer (window status)))
         (url (url page))
         (scheme (quri:uri-scheme url)))
    (spinneret:with-html
      (:nbutton :buffer status :callback-id "status-set-url"
                :title (title page)
                :text (:span :class scheme
                        (when (equal scheme "http") "! ")
                        (render-url url))
                `(nyxt:set-url (buffer (window ,status)))))))

(define-configuration status-buffer
  ((show-tabs-p nil)
   (height *ui-row-height*)
   (style (str:concat %slot-value% *ui-font-css*
           "#container, #controls, #buffers, #url, #url button, #modes, #modes button,
            #controls button, #new-buffer { height: 100%; }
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

(defmethod nyxt/renderer/cef::initialize-listeners :after ((buffer web-buffer))
  (cef:add-user-script
   (cef:web-contents buffer)
   "document.addEventListener('mouseout', event => {
      const links = 'a[href], area[href]';
      if (!event.target.closest(links) || event.relatedTarget?.closest?.(links)) return;
      window.cefQuery({request: JSON.stringify({kind: 'hover', url: ''})});
    }, true);"
   :run-at :document-start))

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

(define-configuration prompt-buffer
  ((style (str:concat %slot-value% *ui-font-css*
           "body * { font-family: inherit !important; font-size: inherit !important; }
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

(defun open-tab-panel (window)
  (setf (nyxt::width (nyxt/mode/buffer-listing:add-buffer-listing-panel window))
        (round (ffi-width window) 10)))

(define-configuration window
  ((window-set-buffer-hook
    (hooks:once-on %slot-value% (window buffer)
      (unless (tab-panel window) (open-tab-panel window))))))

(defun toggle-tab-panel (window)
  (alexandria:if-let ((panel (tab-panel window)))
    (progn
      (setf (visible-p panel) (not (visible-p panel)))
      (nyxt::apply-panel-geometry panel))
    (open-tab-panel window)))

(defmethod format-status-buttons :before ((status status-buffer))
  (spinneret:with-html
    (:nbutton :buffer status :callback-id "toggle-tabs" :id "toggle-tabs"
              :title "Toggle tabs" :text "◧"
              `(toggle-tab-panel (window ,status)))))

;; Cache each buffer's PNG so tab switches don't fetch the icon again.
(defvar *tab-icons* (make-hash-table :weakness :key :synchronized t))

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

(defmethod on-signal-load-started :after ((page web-buffer) url)
  (declare (ignore url))
  (remhash page *tab-icons*))

(defmethod on-signal-load-finished :after ((page web-buffer) url title)
  (declare (ignore title))
  (when (and (not (panel-buffer-p page))
             (member (quri:uri-scheme url) '("http" "https") :test #'equal))
    (alexandria:when-let ((src (fetch-tab-icon page)))
      (when (quri:uri= url (url page))
        (setf (gethash page *tab-icons*) src)
        (dolist (window (window-list))
          (alexandria:when-let* ((panel (tab-panel window))
                                 (mode (find-mode panel 'nyxt/mode/buffer-listing:buffer-listing-mode)))
            (nyxt/mode/buffer-listing::render-buffers mode)))))))

(defmethod enable :after ((mode nyxt/mode/buffer-listing:buffer-listing-mode) &key)
  (when (nyxt/mode/buffer-listing:buffer-listing-panel-p (buffer mode))
    (let* ((listing (nyxt/mode/buffer-listing::listing mode))
           (key (user-interface:item-key listing))
           (row (user-interface:template listing)))
      (setf (user-interface:item-key listing)
            (lambda (page) (cons (gethash page *tab-icons*) (funcall key page)))
            (user-interface:template listing)
            (lambda (page)
              (let ((li (funcall row page)))
                (alexandria:when-let ((src (gethash page *tab-icons*)))
                  (push (make-instance 'user-interface:element :tag :img
                                       :attributes (list :src src :alt "" :draggable "false"))
                        (user-interface:children (first (user-interface:children li)))))
                li))))))

(defmethod style :around ((panel nyxt/mode/buffer-listing:buffer-listing-panel))
  (str:concat (call-next-method) *ui-font-css*
   "body { padding: 0 !important; --grip-width: 6px; }
    body #nyxt-panel-header, ul.list a span:last-child, ul.list > li::after { display: none; }
    body #nyxt-panel-content { inset: 0; padding-top: 0; }
    body #nyxt-panel-content > :not(style) { margin-top: 0; }
    #nyxt-panel-content ul.list { margin: 0; }
    ul.list > li, ul.list > li > a, ul.list a span:first-of-type {
      height: var(--row-height);
    }
    body ul.list a span:first-of-type { font: inherit; text-overflow: clip; }
    body ul.list > li > a { display: flex; align-items: center; gap: 4px; padding: 0 0 0 4px; }
    ul.list a img { width: 16px; height: 16px; flex: none; object-fit: contain; }
    body ul.list button.close {
      top: 0; right: 0; width: var(--row-height); height: 100%;
      box-sizing: content-box; padding-right: var(--grip-width);
    }
    #tab-resizer {
      position: fixed; inset: 0 0 0 auto; width: var(--grip-width); z-index: 2;
      cursor: col-resize; touch-action: none; user-select: none;
    }
    #tab-resizer.right-panel { inset: 0 auto 0 0; }
    body:has(> #tab-resizer.right-panel) ul.list > li > a { padding-left: calc(4px + var(--grip-width)); }"
   (theme:themed-css (theme *browser*)
     `("body ul.list > li > a" :color ,(system-color :theme_bright_dark))
     `("body ul.list > li.current > a, body ul.list > li:hover > a"
       :background-color ,theme:secondary-color :color ,theme:on-secondary-color)
     `("body ul.list button.close" :background-color ,theme:secondary-color)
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

(defun resize-tab-panel (panel)
  (let ((width (ffi-buffer-evaluate-javascript panel "document.getElementById('tab-resizer')?.width")))
    (when (integerp width)
      (setf (nyxt::width panel) width))))

(defmethod on-signal-load-finished :after
    ((panel nyxt/mode/buffer-listing:buffer-listing-panel) url title)
  (declare (ignore title))
  (when (equal (quri:uri-scheme url) "nyxt")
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
       })()"
      (quri:render-uri
       (nyxt::lisp-url :buffer panel :id "resize-tabs"
                       :callback (lambda () (resize-tab-panel panel))))))
    (position-tab-resizer panel)))
