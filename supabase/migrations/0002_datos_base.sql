-- Catálogos reales. No se crean usuarios, profesionales ni reseñas de ejemplo.
insert into countries (code, name, currency_code, default_locale) values ('CL', 'Chile', 'CLP', 'es-CL');

insert into comunas (country_code, region, name)
select 'CL', 'Metropolitana de Santiago', n from unnest(array[
  'Cerrillos','Cerro Navia','Conchalí','El Bosque','Estación Central','Huechuraba','Independencia',
  'La Cisterna','La Florida','La Granja','La Pintana','La Reina','Las Condes','Lo Barnechea','Lo Espejo',
  'Lo Prado','Macul','Maipú','Ñuñoa','Pedro Aguirre Cerda','Peñalolén','Providencia','Pudahuel',
  'Quilicura','Quinta Normal','Recoleta','Renca','San Joaquín','San Miguel','San Ramón','Santiago',
  'Vitacura','Puente Alto','San Bernardo']) as n;

insert into categories (slug, name, sort_order)
select slug, name, ord from unnest(
  array['celulares','computadores','mecanica','electricidad','gasfiteria','construccion','limpieza',
        'peluqueria','belleza','transporte','jardineria','clases','diseno-grafico','informatica',
        'profesionales','otros'],
  array['Reparación de celulares','Reparación de computadores','Mecánica automotriz','Electricidad',
        'Gasfitería','Construcción','Limpieza','Peluquería','Belleza','Transporte','Jardinería',
        'Clases particulares','Diseño gráfico','Informática','Servicios profesionales','Otros servicios']
) with ordinality as t(slug, name, ord);
