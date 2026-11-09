import '../../../../core/services/storage_monitor.dart';
import '../../../mascotas/data/datasources/mascotas_dao.dart';
import '../../data/models/consulta_collection.dart';
import '../../domain/entities/consulta.dart';
import '../../domain/models/attachment_file.dart';
import '../../domain/repositories/i_consultas_repository.dart';
import '../persistence/consultas_dao.dart';

/// Repository implementation with FK validation and storage enforcement
/// 
/// Implements Clean Architecture repository pattern with:
/// - FK validation: mascotaId must exist in MascotasDao
/// - Storage limit: 40MB max via StorageMonitor
/// - Entity/Collection conversion layer
class ConsultasRepositoryImpl implements IConsultasRepository {
  final ConsultasDao _consultasDao;
  final MascotasDao _mascotasDao;
  final StorageMonitor _storageMonitor;
  
  ConsultasRepositoryImpl(
    this._consultasDao,
    this._mascotasDao,
    this._storageMonitor,
  );
  
  @override
  Future<void> create(Consulta consulta) async {
    // FK Validation
    final mascota = await _mascotasDao.getMascotaById(consulta.mascotaId);
    if (mascota == null) {
      throw Exception('Mascota no encontrada con ID: ${consulta.mascotaId}');
    }
    
    // Storage validation (if adjuntos present)
    if (consulta.adjuntos.isNotEmpty) {
      final attachments = consulta.adjuntos.map((base64) => 
        AttachmentFile(
          base64Data: base64,
          filename: 'adjunto',
          type: AttachmentType.image,
          sizeBytes: base64.length,
          uploadedAt: DateTime.now(),
        )
      ).toList();
      
      final storageCheck = await _storageMonitor.canAddFiles(attachments);
      if (!storageCheck.canProceed) {
        throw Exception(storageCheck.message);
      }
    }
    
    // Persist
    final collection = ConsultaCollection.fromEntity(consulta);
    await _consultasDao.create(collection);
  }
  
  @override
  Future<Consulta?> getById(String id) async {
    final collection = _consultasDao.getById(id);
    if (collection == null) return null;
    return collection.toEntity();
  }
  
  @override
  Future<List<Consulta>> getByMascotaId(String mascotaId) async {
    final collections = _consultasDao.getByMascotaId(mascotaId);
    return collections.map((c) => c.toEntity()).toList();
  }
  
  @override
  Future<void> update(Consulta consulta) async {
    // FK Validation (if mascotaId changed)
    final mascota = await _mascotasDao.getMascotaById(consulta.mascotaId);
    if (mascota == null) {
      throw Exception('Mascota no encontrada con ID: ${consulta.mascotaId}');
    }
    
    // Storage validation (if adjuntos present)
    if (consulta.adjuntos.isNotEmpty) {
      final attachments = consulta.adjuntos.map((base64) => 
        AttachmentFile(
          base64Data: base64,
          filename: 'adjunto',
          type: AttachmentType.image,
          sizeBytes: base64.length,
          uploadedAt: DateTime.now(),
        )
      ).toList();
      
      final storageCheck = await _storageMonitor.canAddFiles(attachments);
      if (!storageCheck.canProceed) {
        throw Exception(storageCheck.message);
      }
    }
    
    // Persist
    final collection = ConsultaCollection.fromEntity(consulta);
    await _consultasDao.update(collection);
  }
  
  @override
  Future<void> delete(String id) async {
    await _consultasDao.softDelete(id);
  }
}
