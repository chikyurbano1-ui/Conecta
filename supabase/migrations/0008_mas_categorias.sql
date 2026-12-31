insert into categories (slug, name, sort_order) values
  ('barberia', 'Barbería', 0), ('manicure', 'Manicure y uñas', 0),
  ('cejas-pestanas', 'Cejas y pestañas', 0), ('maquillaje', 'Maquillaje', 0),
  ('masajes', 'Masajes y spa', 0), ('tatuajes', 'Tatuajes y piercing', 0),
  ('cerrajeria', 'Cerrajería', 0), ('pintura', 'Pintura', 0),
  ('carpinteria', 'Carpintería y muebles', 0), ('soldadura', 'Soldadura y herrería', 0),
  ('vidrieria', 'Vidriería', 0), ('electrodomesticos', 'Reparación de electrodomésticos', 0),
  ('climatizacion', 'Climatización y calefont', 0), ('camaras-alarmas', 'Cámaras y alarmas', 0),
  ('vulcanizacion', 'Vulcanización', 0), ('lavado-autos', 'Lavado de autos', 0),
  ('motos-bicicletas', 'Motos y bicicletas', 0), ('fletes', 'Fletes y mudanzas', 0),
  ('lavanderia', 'Lavandería', 0), ('costura', 'Costura y arreglos de ropa', 0),
  ('calzado', 'Reparación de calzado', 0), ('mascotas', 'Mascotas y veterinaria', 0),
  ('comida', 'Comida y banquetería', 0), ('pasteleria', 'Pastelería', 0),
  ('eventos', 'Eventos y animación', 0), ('fotografia', 'Fotografía y video', 0),
  ('imprenta', 'Imprenta y publicidad', 0), ('cuidado', 'Cuidado de niños y adultos mayores', 0),
  ('deporte', 'Entrenador personal', 0)
on conflict (slug) do nothing;

-- Orden por cercanía de rubro; "Otros servicios" siempre al final.
update categories c set sort_order = o.pos
from unnest(array[
  'barberia', 'peluqueria', 'belleza', 'manicure', 'cejas-pestanas', 'maquillaje', 'masajes',
  'tatuajes', 'celulares', 'computadores', 'informatica', 'electrodomesticos', 'electricidad',
  'gasfiteria', 'climatizacion', 'cerrajeria', 'construccion', 'pintura', 'carpinteria',
  'soldadura', 'vidrieria', 'limpieza', 'jardineria', 'camaras-alarmas', 'mecanica',
  'vulcanizacion', 'lavado-autos', 'motos-bicicletas', 'transporte', 'fletes', 'lavanderia',
  'costura', 'calzado', 'mascotas', 'comida', 'pasteleria', 'eventos', 'fotografia',
  'diseno-grafico', 'imprenta', 'clases', 'deporte', 'cuidado', 'profesionales', 'otros'
]) with ordinality as o(slug, pos)
where c.slug = o.slug;
