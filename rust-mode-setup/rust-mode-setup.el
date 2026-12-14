;;; rust-setup.el --- Rust development setup  -*- lexical-binding: t; -*-

(require 'json)
(require 'project)
(require 'eglot)


;;; Cargo

(defvar mnas-rust-cargo-commands
  '("check"
    "build"
    "run"
    "test"
    "clippy")
  "Cargo commands offered by `mnas-rust-cargo'.")

(defun mnas-rust-cargo ()
  "Select and run a Cargo command in the current project."
  (interactive)
  (let* ((subcommand
          (completing-read
           "Cargo: "
           mnas-rust-cargo-commands
           nil
           t))
         (compile-command
          (concat "cargo " subcommand)))
    (call-interactively #'project-compile)))


;;; GDB

(setq gdb-many-windows t)

(defun mnas-rust-cargo-package-name ()
  "Return the Cargo package name for the current project."
  (let* ((project (project-current t))
         (root (project-root project))
         (default-directory root)
         (json-object-type 'alist)
         (json-array-type 'list)
         (data
          (json-read-from-string
           (shell-command-to-string
            "cargo metadata --no-deps --format-version 1")))
         (packages (alist-get 'packages data))
         (package (car packages)))
    (alist-get 'name package)))

(defun mnas-rust-gdb ()
  "Start rust-gdb for the current Cargo project."
  (interactive)
  (let* ((project (project-current t))
         (root (project-root project))
         (package-name (mnas-rust-cargo-package-name))
         (executable
          (expand-file-name
           (concat "target/debug/" package-name)
           root))
         (default-directory root))
    (unless (file-executable-p executable)
      (user-error
       "Executable does not exist: %s; run cargo build first"
       executable))
    (gdb
     (format
      "rust-gdb -i=mi %s"
      (shell-quote-argument executable)))))


;;; Rust buffer setup

(defun mnas-rust-setup ()
  "Set up development facilities for a Rust buffer."
  (setq-local compile-command "cargo check")
  (add-hook 'before-save-hook
            #'eglot-format-buffer
            nil
            t))


;;; rust-mode

(use-package rust-mode
  :ensure t
  :hook
  ((rust-mode . eglot-ensure)
   (rust-mode . mnas-rust-setup))
  :bind
  (:map rust-mode-map
        ("C-c C-a" . eglot-code-actions)
        ("C-c C-c" . mnas-rust-cargo)
        ("C-c C-d" . mnas-rust-gdb)))


;;; Eglot

(add-to-list
 'eglot-server-programs
 '(rust-mode . ("/usr/lib/rustup/bin/rust-analyzer")))

(provide 'rust-mode-setup)

;;; rust-setup.el ends here
