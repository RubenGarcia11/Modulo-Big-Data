class FranjaHoraria:
    def __init__(self, inicio, fin):
        self.__inicio = self._a_minutos(inicio)
        self.__fin = self._a_minutos(fin)

    def _a_minutos(self, texto):
        horas, minutos = texto.split(":")
        return int(horas) * 60 + int(minutos)

    def __len__(self):
        return self.__fin - self.__inicio

    def __contains__(self, hora):
        return self.__inicio <= self._a_minutos(hora) < self.__fin

    def solapa(self, otra):
        return self.__inicio < otra.__fin and otra.__inicio < self.__fin

    def __lt__(self, otra):
        return self.__inicio < otra.__inicio

    def __str__(self):
        def fmt(m):
            return f"{m // 60:02d}:{m % 60:02d}"
        return f"{fmt(self.__inicio)}-{fmt(self.__fin)}"


class Sala:
    def __init__(self, nombre, capacidad):
        self.nombre = nombre
        self.capacidad = capacidad
        self.__reservas = []  # tuplas (franja, responsable, asistentes)

    def reservar(self, inicio, fin, responsable, asistentes):
        if asistentes > self.capacidad:
            return "RECHAZADA: aforo"
        nueva = FranjaHoraria(inicio, fin)
        for franja, resp, _ in self.__reservas:
            if nueva.solapa(franja):
                return f"RECHAZADA: solapa con {franja} ({resp})"
        self.__reservas.append((nueva, responsable, asistentes))
        return f"OK {nueva}"

    def ocupada_a(self, hora):
        for franja, responsable, _ in self.__reservas:
            if hora in franja:
                return responsable
        return None

    def ocupacion(self, jornada_min=600):
        reservado = sum([len(franja) for franja, _, _ in self.__reservas])
        return round(100 * reservado / jornada_min, 1)

    def agenda(self):
        ordenadas = sorted(self.__reservas, key=lambda r: r[0])
        return "\n".join([f"{f} · {resp} ({asis} pers.)" for f, resp, asis in ordenadas])


sala = Sala("Atlas", 8)
print(sala.reservar("10:00", "11:30", "Ana", 6))
print(sala.reservar("09:00", "10:00", "Luis", 4))
print(sala.reservar("11:00", "12:00", "Marta", 5))
print(sala.reservar("12:00", "12:45", "Iker", 12))
print(sala.reservar("15:15", "16:00", "Iker", 7))
print(sala.agenda())
print(sala.ocupada_a("10:59"), sala.ocupada_a("11:30"), sala.ocupada_a("15:15"))
print("Ocupación:", sala.ocupacion(), "%")
f = FranjaHoraria("08:45", "09:20")
print(f, len(f), "09:20" in f)
