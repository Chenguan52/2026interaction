import os
os.environ["KMP_DUPLICATE_LIB_OK"] = "TRUE"
os.environ["HF_HUB_DISABLE_SYMLINKS_WARNING"] = "1"


import torch
import gradio as gr
from diffusers import AutoPipelineForText2Image

model_id = "stabilityai/sd-turbo"
use_cuda = torch.cuda.is_available()
dtype = torch.float16 if use_cuda else torch.float32
device = "cuda" if use_cuda else "cpu"

pipe = AutoPipelineForText2Image.from_pretrained(
    model_id,
    torch_dtype=dtype,
    low_cpu_mem_usage=True,
).to(device)


def generate_image(prompt):
    if not prompt or not prompt.strip():
        return None
    return pipe(prompt.strip(), num_inference_steps=2, guidance_scale=0.0).images[0]


with gr.Blocks() as demo:
    prompt = gr.Textbox(label="請輸入提示詞：", placeholder="e.g. a cute corgi in a sunlit forest")
    btn = gr.Button("產生影像")
    out = gr.Image(label="產生的影像")
    btn.click(generate_image, inputs=prompt, outputs=out)

demo.launch(share=True)