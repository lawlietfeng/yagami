"""每种材质一行，从阴影到亮部。序号同时写入 Blender 的材质通道。"""

RAMPS = {
    "ink": "0f0c20 191327 211e35 393145 554562",
    "pants": "121222 211e35 2d3149 424b63 57637b",
    "cloth": "111228 191d38 27304b 334866 4b6382 6d869b",
    "lining": "17182f 252844 343e60 496080 6789a3 99afc1",
    "seam": "25263b 404c63 64768b 95a2aa c3bdb8",
    "leather": "1a1226 29192d 432c39 5c3f46 83594f a97660",
    "boot": "150f20 24172a 372133 54323c 754646 936354",
    "gold": "4a2332 875032 b8763b ebaa4f fdda7a fff5b0",
    "steel": "252037 433954 625e78 9295a6 b7bdc6 e6dfd0 ffecca",
    "steel_lip": "484158 7b7684 aeadb0 e5ddc9 ffeac4 fffbd9",
    "red": "450f2b 7f1735 b61d34 d93234 ff5439 ff8951",
    "red_low": "390e27 681732 971c31 c42b32 e43e35",
    "face": "9b5460 c27466 e4997c f5b497 ffd2aa ffe3be",
    "blush": "743f54 994e55 c68072 e59f7d fac399",
    "white": "75607a b09a9b ead7c2 fff6ce",
    "eye": "122237 20405c 3f898b 7fcfc5 b5fff2",
    "hair": "60506b 897593 aba1b7 cec8d3 e9e6e0 fff9e6",
    "hair_low": "4e405e 72627b 90829f b6aec2 d9d8df f4eee2",
    "hair_hi": "92809a b7adc1 dcd7dc f5efe2 fffbe9",
    "blade": "475676 657996 8aa3bb b9cad9 dceaf1 f7fdff ffffff",
}
NAMES = ["empty", *RAMPS]
