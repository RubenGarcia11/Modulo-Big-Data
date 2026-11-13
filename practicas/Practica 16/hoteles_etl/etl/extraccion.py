def leer_lineas(texto):
    """Devuelve las líneas del CSV sin la cabecera."""
    return texto.split("\n")[1:]
