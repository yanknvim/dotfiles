;; -*- lexical-binding: nil -*-

(use-package emacs
  :init
  (global-auto-revert-mode 1)           ;; 外部変更されたファイルを自動再読み込み

  (menu-bar-mode -1)                    ;; メニューバーを非表示
  (tool-bar-mode -1)                    ;; ツールバーを非表示
  (scroll-bar-mode -1)                  ;; スクロールバーを非表示
  (fringe-mode 8)                       ;; 左右の余白（フリンジ）を 8px に設定
  (window-divider-mode 1)               ;; 画面分割時の境界線を表示
  (set-face-attribute 'default nil
                      :family "MonaspiceNe Nerd Font Mono"
                      :height 120)      ;; フォント設定（Monaspace Neon / 12pt）
  (dolist (target '(japanese-jisx0208 katakana-jisx0201 kana han cjk-misc))
    (set-fontset-font t target (font-spec :family "UDEV Gothic"))) ;; 日本語フォント

  (global-display-line-numbers-mode 1)  ;; 行番号を表示（絶対行番号）
  (column-number-mode 1)                ;; モードラインに列番号を表示
  (global-hl-line-mode 1)               ;; カーソル行をハイライト

  :custom
  (use-short-answers t)                 ;; yes/no を y/n に短縮
  (inhibit-startup-screen t)            ;; 起動時のスタート画面を非表示
  (initial-scratch-message nil)         ;; *scratch* の初期メッセージを削除
  (ring-bell-function 'ignore)          ;; ビープ音を無効化

  (frame-resize-pixelwise t)            ;; フレームサイズをピクセル単位に統一
  (line-spacing 0.2)                    ;; 行間を広げる
  (window-divider-default-right-width 2)  ;; 画面分割時の右境界線の太さ
  (window-divider-default-bottom-width 2) ;; 画面分割時の下境界線の太さ

  (show-paren-delay 0)                  ;; 対応する括弧を即座に強調

  (indent-tabs-mode nil)                ;; インデントにタブ文字を使わずスペースを使用
  (tab-width 4)                         ;; タブ幅を 4 に設定

  (make-backup-files nil)               ;; バックアップファイルを作らない
  (auto-save-default nil)               ;; 自動保存ファイルを作らない
  (create-lockfiles nil)                ;; ロックファイルを作らない

  (scroll-step 1)                       ;; 1行ずつスクロール
  (scroll-conservatively 10000)         ;; 画面端で大きくジャンプしないようにする

  :bind
  (("C-x C-k" . kill-current-buffer)))  ;; 確認なしで現在のバッファを閉じる

(use-package solarized-theme
  :ensure t
  :config
  (load-theme 'solarized-dark t))

(use-package org
  :hook
  (org-mode . visual-line-mode)          ;; 長い行を自然に折り返し表示

  :bind
  (("C-c a" . org-agenda)                ;; どこからでも Agenda を開く
   ("C-c c" . org-capture)               ;; どこからでも Capture を開く
   ("C-c l" . org-store-link))           ;; 現在の箇所へのリンクを記憶

  :custom
  (org-directory "~/org")                ;; Org ファイルの保存フォルダ
  (org-agenda-files (list "~/org"))      ;; ~/org 全体を Agenda 集計対象にする

  (org-startup-folded 'content)          ;; 起動時は見出しを一覧表示
  (org-startup-indented t)               ;; 見出し階層に合わせてインデント表示
  (org-hide-emphasis-markers t)          ;; *太字* や ~コード~ の記号を非表示
  (org-return-follows-link t)            ;; リンク上で Enter を押すと開く
  (org-startup-with-link-previews t)     ;; 画像リンクを最初からインライン表示（Org 9.8+）

  (org-todo-keywords
   '((sequence "TODO(t)" "NEXT(n)" "WAIT(w)" "|" "DONE(d)")))
  (org-log-done 'time)                   ;; DONE にした日時を自動記録
  (org-log-into-drawer t)                ;; 状態変更ログ等を :LOGBOOK: に収納

  (org-capture-templates
   '(("t" "Task" entry (file+headline "~/org/inbox.org" "Tasks")
      "* TODO %?\n  %U\n")
     ("n" "Note" entry (file+headline "~/org/notes.org" "Notes")
      "* %?\n  %U\n")
     ("j" "Journal" entry (file+olp+datetree "~/org/journal.org")
      "* %?\n  %U\n")))

  (org-refile-targets '((org-agenda-files :maxlevel . 3)))
  (org-refile-use-outline-path 'file)
  (org-outline-path-complete-in-steps nil))
