#!/bin/bash
# Session Init Hook — 簡化版
# 偵測專案環境資訊，透過 stdout 注入 Claude 上下文
#
# 用法：在 settings.json 的 SessionStart hook 中設定
# stdin: Claude 提供的 JSON（含 session_id, cwd 等）
# stdout: 注入 Claude 上下文的內容
# stderr: 除錯訊息（verbose 模式可見）

set -euo pipefail

# 從 stdin 讀取 hook input
INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)
CWD="${CWD:-$(pwd)}"

# --- 偵測套件管理器 ---
detect_package_manager() {
  local dir="$1"

  if [[ -f "$dir/bun.lockb" || -f "$dir/bun.lock" ]]; then
    echo "bun"
  elif [[ -f "$dir/pnpm-lock.yaml" ]]; then
    echo "pnpm"
  elif [[ -f "$dir/yarn.lock" ]]; then
    echo "yarn"
  elif [[ -f "$dir/package-lock.json" ]]; then
    echo "npm"
  else
    echo ""
  fi
}

# --- 偵測語言 ---
detect_languages() {
  local dir="$1"
  local langs=()

  [[ -f "$dir/package.json" ]] && langs+=("JavaScript/Node.js")
  [[ -f "$dir/tsconfig.json" ]] && langs+=("TypeScript")
  [[ -f "$dir/requirements.txt" || -f "$dir/pyproject.toml" || -f "$dir/setup.py" ]] && langs+=("Python")
  [[ -f "$dir/go.mod" ]] && langs+=("Go")
  [[ -f "$dir/Cargo.toml" ]] && langs+=("Rust")
  [[ -f "$dir/Gemfile" ]] && langs+=("Ruby")
  [[ -f "$dir/build.gradle" || -f "$dir/pom.xml" ]] && langs+=("Java")
  [[ -f "$dir/Package.swift" ]] && langs+=("Swift")
  [[ -f "$dir/composer.json" ]] && langs+=("PHP")

  echo "${langs[*]:-}"
}

# --- 偵測框架 ---
detect_frameworks() {
  local dir="$1"
  local frameworks=()

  if [[ -f "$dir/package.json" ]]; then
    local pkg
    pkg=$(cat "$dir/package.json" 2>/dev/null)

    echo "$pkg" | jq -e '.dependencies.next // .devDependencies.next' &>/dev/null && frameworks+=("Next.js")
    echo "$pkg" | jq -e '.dependencies.react // .devDependencies.react' &>/dev/null && frameworks+=("React")
    echo "$pkg" | jq -e '.dependencies.vue // .devDependencies.vue' &>/dev/null && frameworks+=("Vue")
    echo "$pkg" | jq -e '.dependencies.express // .devDependencies.express' &>/dev/null && frameworks+=("Express")
    echo "$pkg" | jq -e '.dependencies.fastify // .devDependencies.fastify' &>/dev/null && frameworks+=("Fastify")
  fi

  [[ -f "$dir/manage.py" ]] && frameworks+=("Django")
  [[ -f "$dir/Dockerfile" ]] && frameworks+=("Docker")

  echo "${frameworks[*]:-}"
}

# --- 主要邏輯 ---

PM=$(detect_package_manager "$CWD")
LANGS=$(detect_languages "$CWD")
FRAMEWORKS=$(detect_frameworks "$CWD")

# stderr: 除錯用
echo "[SessionInit] cwd: $CWD" >&2
[[ -n "$PM" ]] && echo "[SessionInit] package manager: $PM" >&2
[[ -n "$LANGS" ]] && echo "[SessionInit] languages: $LANGS" >&2
[[ -n "$FRAMEWORKS" ]] && echo "[SessionInit] frameworks: $FRAMEWORKS" >&2

# stdout: 注入 Claude 上下文
OUTPUT=""

if [[ -n "$LANGS" || -n "$FRAMEWORKS" || -n "$PM" ]]; then
  OUTPUT="Project environment:"
  [[ -n "$LANGS" ]] && OUTPUT="$OUTPUT\n  Languages: $LANGS"
  [[ -n "$FRAMEWORKS" ]] && OUTPUT="$OUTPUT\n  Frameworks: $FRAMEWORKS"
  [[ -n "$PM" ]] && OUTPUT="$OUTPUT\n  Package manager: $PM"
  printf "%b\n" "$OUTPUT"
fi

exit 0
