class Notificador:
    def __init__(self, canal):
        self.canal = canal

    def version():
        return "Notificador v2.4"


n = Notificador("email")
print(Notificador.version())
try:
    print(n.version())
except TypeError as e:
    print("TypeError:", e)
