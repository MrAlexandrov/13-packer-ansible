from flask import Flask

app = Flask(__name__)


@app.get("/")
def index():
    return "PR13 | Maxim Alexandrov | group 251\n"
