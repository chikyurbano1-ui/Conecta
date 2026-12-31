enum ProviderType {
  independent('A domicilio', {'independent_proof': 'Inicio de actividades (SII)'}),
  business('Con local', {
    'local_photo': 'Foto del local',
    'local_permit': 'Patente municipal',
  }),
  professional('Con título', {'certificate': 'Título profesional'});

  const ProviderType(this.label, this.documents);

  final String label;

  /// Documentos exigidos: tipo en la base de datos y nombre visible.
  final Map<String, String> documents;
}
