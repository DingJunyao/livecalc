"""Claude Code CLI 后端：调本机 claude 子进程。需 claude 在 PATH。"""
import asyncio
import os
import shutil
import subprocess
import tempfile
from typing import Sequence

from app.services.translate.base import (
    FOOD_TRANSLATION_SYSTEM_PROMPT,
    ImagePart,
)
from app.services.translate.openai_compat import OpenAICompatTranslator

# CLI 没有「图片入参」：图片落临时文件，提示模型用 Read 工具查看。
# Read 只能访问工作目录与 --add-dir 授权的目录，临时目录必须一并授权。
_IMAGE_FILE_HINT = (
    "图片文件路径（请先用 Read 工具查看图片，再作答）：\n{paths}"
)
_IMAGE_EXTENSIONS = {
    "image/jpeg": "jpg",
    "image/jpg": "jpg",
    "image/png": "png",
    "image/webp": "webp",
    "image/gif": "gif",
}


class ClaudeCodeTranslator:
    name = "claude_code"

    def __init__(self, timeout: int, batch_size: int = 50, cli_path: str | None = None):
        self.timeout = timeout
        self.batch_size = batch_size
        self.cli_path = cli_path or shutil.which("claude") or "claude"

    async def _run_cli(self, prompt: str, extra_args: Sequence[str] = ()) -> str:
        """调本机 claude CLI：prompt 经 stdin 传入，用同步 subprocess + asyncio.to_thread。

        Windows 上 asyncio.create_subprocess_exec 在 SelectorEventLoop 下会抛
        NotImplementedError（子进程传输未实现），故改用线程跑同步 subprocess.run
        （与参考项目 HowToCook_json_organizer 一致），避开事件循环子进程。
        """
        def _sync() -> str:
            result = subprocess.run(
                [self.cli_path, "-p", "--allowedTools", "Read,Write", *extra_args],
                input=prompt,
                capture_output=True, text=True,
                timeout=self.timeout,
                encoding="utf-8",
            )
            return result.stdout.strip()

        return await asyncio.to_thread(_sync)

    async def complete_with_image(
        self, prompt: str, system_prompt: str, images: Sequence[ImagePart]
    ) -> str:
        """多模态补全：图片写入临时目录并在提示里给出路径，由模型用 Read 工具查看。

        临时目录经 --add-dir 授权（否则 headless 模式下 Read 工作目录外的文件会被拒），
        调用结束即删除。
        """
        tmpdir = tempfile.mkdtemp(prefix="livecalc_vision_")
        try:
            paths = []
            for index, image in enumerate(images):
                path = os.path.join(
                    tmpdir, f"image_{index}.{_IMAGE_EXTENSIONS.get(image.media_type, 'jpg')}")
                with open(path, "wb") as handle:
                    handle.write(image.data)
                paths.append(path)
            user = prompt + "\n\n" + _IMAGE_FILE_HINT.format(paths="\n".join(paths))
            return await self._run_cli(
                system_prompt + "\n\n" + user, extra_args=("--add-dir", tmpdir))
        finally:
            shutil.rmtree(tmpdir, ignore_errors=True)

    async def complete(self, prompt: str, system_prompt: str) -> str:
        """通用补全（非翻译场景）：system + 原始 prompt 直接喂 CLI，不加翻译指令。"""
        return await self._run_cli(system_prompt + "\n\n" + prompt)

    async def translate_batch(self, texts: list[str], system_prompt: str = FOOD_TRANSLATION_SYSTEM_PROMPT) -> list[str]:
        results: list[str] = []
        for i in range(0, len(texts), self.batch_size):
            chunk = texts[i:i + self.batch_size]
            prompt = system_prompt + "\n\n" + OpenAICompatTranslator._build_prompt(chunk)
            content = await self._run_cli(prompt)
            lines = [ln.strip() for ln in content.splitlines() if ln.strip()]
            for j in range(len(chunk)):
                results.append(lines[j] if j < len(lines) else "")
        return results

    async def health_check(self) -> bool:
        if not shutil.which("claude"):
            return False
        try:
            out = await self.translate_batch(["Water"])
            return bool(out and out[0])
        except Exception:
            return False
