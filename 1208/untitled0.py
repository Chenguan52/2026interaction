import os
import re
import torch
import gradio as gr
from transformers import pipeline

os.environ.setdefault("HF_HUB_DISABLE_SYMLINKS_WARNING", "1")

MODEL_ID = "Qwen/Qwen2.5-1.5B-Instruct"
DEVICE = 0 if torch.cuda.is_available() else -1

text_generator = pipeline(
    "text-generation",
    model=MODEL_ID,
    device=DEVICE,
    dtype="auto",
)


def is_primarily_chinese(text: str) -> bool:
    """判斷輸入是否以中文字為主"""
    cjk_chars = len(re.findall(r"[\u4e00-\u9fff]", text))
    ascii_letters = len(re.findall(r"[A-Za-z]", text))
    return cjk_chars >= ascii_letters


def build_chat_prompt(message: str, history: list) -> str:
    """依使用者輸入語言設定回覆語言，並帶入對話紀錄"""
    if is_primarily_chinese(message):
        system_prompt = (
            "你是一個友善、實用的 AI 聊天機器人。"
            "請一律使用自然流暢的繁體中文回答使用者的問題，不要用英文回覆。"
        )
    else:
        system_prompt = (
            "You are a friendly and helpful AI chatbot. "
            "Always reply naturally in English, matching the user's language."
        )

    messages = [{"role": "system", "content": system_prompt}]

    # 帶入先前的多輪對話紀錄（相容 Gradio messages 格式）
    for item in history or []:
        if isinstance(item, dict) and "role" in item and "content" in item:
            if item["role"] in ("user", "assistant") and isinstance(item["content"], str):
                messages.append({"role": item["role"], "content": item["content"]})

    messages.append({"role": "user", "content": message})

    if getattr(text_generator.tokenizer, "chat_template", None):
        return text_generator.tokenizer.apply_chat_template(
            messages,
            tokenize=False,
            add_generation_prompt=True,
        )

    # 若無 chat_template 則退回純文字拼接
    formatted = [f"System: {system_prompt}"]
    for msg in messages[1:]:
        role_label = "User" if msg["role"] == "user" else "Assistant"
        formatted.append(f"{role_label}: {msg['content']}")
    formatted.append("Assistant:")
    return "\n".join(formatted)


def chat_respond(message: str, history: list) -> str:
    if not message or not message.strip():
        return ""

    prompt = build_chat_prompt(message.strip(), history)
    outputs = text_generator(
        prompt,
        max_new_tokens=512,
        do_sample=True,
        temperature=0.7,
        top_p=0.9,
        return_full_text=False,
    )
    return outputs[0]["generated_text"].strip()


demo = gr.ChatInterface(
    fn=chat_respond,
    title="中／英雙語聊天機器人",
    description="輸入中文會以繁體中文回覆；輸入英文會以英文回覆。",
    examples=[
        "你好！可以簡單介紹一下自己嗎？",
        "Hi! Can you give me three tips for staying focused while studying?",
    ],
)

if __name__ == "__main__":
    demo.launch(debug=True)
    