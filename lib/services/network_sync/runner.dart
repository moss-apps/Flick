import '../../data/entities/network_server_entity.dart';
import '../../data/entities/network_sync_job_entity.dart';
import '../../data/repositories/network_sync_repository.dart';
import '../library_scanner_service.dart' show ScanProgress;
import '../sources/network_source_service.dart';
import 'context.dart';
import 'failure.dart';
import 'network_sync_models.dart';
import 'retry_policy.dart';
import 'writer.dart';

/// Executes one persisted sync job against a protocol adapter, coalescing
/// progress writes and committing only through the atomic finalizer.
class NetworkSyncRunner {
  NetworkSyncRunner({
    required NetworkSyncRepository repository,
    required NetworkSyncWriter writer,
    NetworkSyncRetryPolicy? retryPolicy,
    NetworkSourceService Function(String protocol)? serviceResolver,
  }) : _repository = repository,
       _writer = writer,
       _retryPolicy = retryPolicy ?? NetworkSyncRetryPolicy(),
       _serviceResolver = serviceResolver ?? networkSourceServiceFor;

  final NetworkSyncRepository _repository;
  final NetworkSyncWriter _writer;
  final NetworkSyncRetryPolicy _retryPolicy;
  final NetworkSourceService Function(String protocol) _serviceResolver;

  static const Duration _progressPersistInterval = Duration(seconds: 2);

  Future<NetworkSyncJobSnapshot> run({
    required NetworkServerEntity server,
    required NetworkSyncJobEntity queuedJob,
    required void Function(NetworkSyncJobSnapshot snapshot) onUpdate,
  }) async {
    final serverId = server.id;
    final generation = queuedJob.generation;
    final trigger = NetworkSyncTrigger.parse(queuedJob.trigger);
    final requestedMode = trigger == NetworkSyncTrigger.scheduled
        ? NetworkSyncMode.automatic
        : NetworkSyncMode.parse(queuedJob.requestedMode ?? queuedJob.mode);
    final fingerprint = NetworkSyncRepository.configFingerprint(server);

    var job = await _repository.startJob(
      serverId,
      generation,
      mode: requestedMode.name,
      configFingerprint: fingerprint,
    );
    if (job == null) {
      final current = await _repository.getJob(serverId);
      return current ?? NetworkSyncRepository.jobToSnapshot(queuedJob);
    }
    job.configFingerprint = fingerprint;
    var songsAddedTotal = 0;
    var songsUpdatedTotal = 0;

    NetworkSyncJobSnapshot snapshot() =>
        NetworkSyncRepository.jobToSnapshot(job!);

    void emit() => onUpdate(snapshot());

    var lastPersist = DateTime.now();

    Future<void> persistProgress({bool force = false}) async {
      final now = DateTime.now();
      if (!force && now.difference(lastPersist) < _progressPersistInterval) {
        return;
      }
      lastPersist = now;
      final current = await _repository.getJobEntity(serverId);
      if (current == null ||
          current.generation != generation ||
          NetworkSyncStatus.parse(current.status) !=
              NetworkSyncStatus.running) {
        return;
      }
      final updated = await _repository.updateRunningJob(serverId, generation, (
        row,
      ) {
        row
          ..stage = job!.stage
          ..songsFound = job.songsFound
          ..songsProcessed = job.songsProcessed
          ..totalItems = job.totalItems
          ..itemsProcessed = job.itemsProcessed
          ..currentItem = job.currentItem;
      });
      if (updated != null) {
        job!.cancelRequested = updated.cancelRequested;
        job.finalizationStarted = updated.finalizationStarted;
      }
    }

    Future<bool> isCancelled() async {
      final current = await _repository.getJobEntity(serverId);
      if (current == null ||
          current.generation != generation ||
          NetworkSyncStatus.parse(current.status) !=
              NetworkSyncStatus.running ||
          current.finalizationStarted) {
        return true;
      }
      return current.cancelRequested;
    }

    Future<void> transitionStage(NetworkSyncStage stage) async {
      job!
        ..stage = stage.name
        ..updatedAt = DateTime.now();
      emit();
      final updated = await _repository.updateRunningJob(
        serverId,
        generation,
        (row) => row.stage = stage.name,
      );
      if (updated == null) {
        throw const NetworkSyncCancelledException();
      }
      job!.cancelRequested = updated.cancelRequested;
    }

    final checkpoint = await _repository.getCheckpointEntity(serverId);
    final validCheckpoint =
        checkpoint != null &&
        checkpoint.protocol == server.protocol &&
        checkpoint.configFingerprint == fingerprint &&
        checkpoint.complete;
    final scope = await _repository.getScopeEntity(serverId);
    final pendingScope = scope?.hasPendingScope ?? false;
    if (trigger == NetworkSyncTrigger.scheduled && pendingScope) {
      // Scheduled maintenance never applies or clears a user's pending scope
      // edit. Cancel the queued generation cleanly without walking.
      final finished = await _repository.finishJob(
        serverId,
        generation,
        NetworkSyncStatus.cancelled,
        retryCount: 0,
      );
      if (finished != null) job = finished;
      emit();
      return snapshot();
    }
    final applyPendingScope =
        pendingScope && requestedMode != NetworkSyncMode.playlistsOnly;
    final targetIsEntire = applyPendingScope
        ? scope!.pendingIsEntire
        : (scope?.activeIsEntire ?? true);
    final targetRootIds = applyPendingScope
        ? scope!.pendingRootIds
        : (scope?.activeRootIds ?? const <String>[]);
    final effectiveMode = switch (requestedMode) {
      NetworkSyncMode.playlistsOnly => NetworkSyncMode.playlistsOnly,
      NetworkSyncMode.full => NetworkSyncMode.full,
      NetworkSyncMode.automatic || NetworkSyncMode.incremental =>
        (validCheckpoint && !pendingScope)
            ? NetworkSyncMode.incremental
            : NetworkSyncMode.full,
    };

    late final NetworkSyncContext context;
    context = NetworkSyncContext(
      server: server,
      generation: generation,
      mode: effectiveMode,
      initialCursor: validCheckpoint ? checkpoint.cursor : null,
      initialRevision: validCheckpoint ? checkpoint.revision : null,
      hasCompletedCheckpoint: validCheckpoint,
      scopeTracking: effectiveMode != NetworkSyncMode.playlistsOnly,
      scopeIsEntire: targetIsEntire,
      scopeRootIds: List<String>.unmodifiable(targetRootIds),
      scopeRevision: scope?.revision ?? 0,
      retryPolicy: _retryPolicy,
      hasUnobservedExistingSongsCallback: () =>
          _repository.hasUnobservedSongs(serverId, generation),
      checkCancelledCallback: () async {
        if (await isCancelled()) {
          throw const NetworkSyncCancelledException();
        }
      },
      onProgress: (update) {
        if (update.stage != null) job!.stage = update.stage!.name;
        if (update.currentItem != null) job!.currentItem = update.currentItem;
        if (update.songsFoundDelta != 0) {
          job!.songsFound += update.songsFoundDelta;
        }
        if (update.songsProcessedDelta != 0) {
          job!.songsProcessed += update.songsProcessedDelta;
        }
        if (update.itemsProcessedDelta != 0) {
          job!.itemsProcessed += update.itemsProcessedDelta;
        }
        if (update.totalItems != null) {
          job!.totalItems = update.totalItems!;
        }
        emit();
      },
      writeSongsCallback: (observations) async {
        if (await isCancelled()) {
          throw const NetworkSyncCancelledException();
        }
        final result = await _writer.writeObservations(
          server: server,
          generation: generation,
          observations: observations,
        );
        songsAddedTotal += result.addedCount;
        songsUpdatedTotal += result.updatedCount;
        job!
          ..songsAdded = songsAddedTotal
          ..songsUpdated = songsUpdatedTotal
          ..songsProcessed += result.written
          ..songsFound = job.songsFound < job.songsProcessed
              ? job.songsProcessed
              : job.songsFound;
        emit();
        await persistProgress();
      },
    );

    Future<NetworkSyncJobEntity?> finishSafe(
      NetworkSyncStatus status, {
      NetworkSyncStage? stage,
      String? failureCode,
    }) {
      return _repository.finishJob(
        serverId,
        generation,
        status,
        stage: stage,
        failureCode: failureCode,
        effectiveMode: context.mode,
        reconciliation: context.reconciliation,
        retryCount: context.retryCount,
        songsAdded: songsAddedTotal,
        songsUpdated: songsUpdatedTotal,
        songsFound: job?.songsFound,
        songsProcessed: job?.songsProcessed,
      );
    }

    try {
      await transitionStage(NetworkSyncStage.connecting);
      final service = _serviceResolver(server.protocol);
      await for (final progress in service.syncLibrary(
        server,
        context: context,
      )) {
        await context.checkCancelled();
        _applyScanProgress(job, progress);
        emit();
        await persistProgress();
      }
      await context.flushSongs();
      await context.checkCancelled();

      if (context.incomplete) {
        final failure =
            context.incompleteFailure ??
            const NetworkSyncFailure(
              NetworkSyncFailureCode.incompleteTraversal,
            );
        await _repository.recordAttemptFailure(
          server: server,
          generation: generation,
          failureCode: failure.code,
        );
        final status = job.songsProcessed > 0
            ? NetworkSyncStatus.partial
            : NetworkSyncStatus.failed;
        final finished = await finishSafe(
          status,
          stage: job.stage == NetworkSyncStage.finalizing.name
              ? NetworkSyncStage.reconciling
              : NetworkSyncStage.parse(job.stage),
          failureCode: failure.code.name,
        );
        if (finished != null) job = finished;
        emit();
        return snapshot();
      }

      // Enter atomic finalization: cancellation is now disabled and verified
      // again inside the finalization transaction.
      context.finalizationStarted = true;
      job
        ..stage = NetworkSyncStage.finalizing.name
        ..finalizationStarted = true;
      emit();
      final progressSnapshot = job;
      final finalizing = await _repository.updateRunningJob(
        serverId,
        generation,
        (row) {
          row
            ..stage = NetworkSyncStage.finalizing.name
            ..finalizationStarted = true
            ..effectiveMode = effectiveMode.name
            ..reconciliation = context.reconciliation.name
            ..songsAdded = songsAddedTotal
            ..songsUpdated = songsUpdatedTotal
            ..retryCount = context.retryCount
            ..songsFound = progressSnapshot.songsFound
            ..songsProcessed = progressSnapshot.songsProcessed
            ..totalItems = progressSnapshot.totalItems
            ..itemsProcessed = progressSnapshot.itemsProcessed;
        },
      );
      if (finalizing == null) {
        return snapshot();
      }

      final result = await _writer.finalize(
        server: server,
        generation: generation,
        mode: context.mode,
        context: context,
      );
      switch (result.outcome) {
        case NetworkSyncFinalizeOutcome.success:
          final current = await _repository.getJobEntity(serverId);
          if (current != null) job = current;
          emit();
          return snapshot();
        case NetworkSyncFinalizeOutcome.emptyLibraryRefused:
          final current = await _repository.getJobEntity(serverId);
          if (current != null) job = current;
          emit();
          return snapshot();
        case NetworkSyncFinalizeOutcome.notOwner:
          final current = await _repository.getJobEntity(serverId);
          if (current != null) job = current;
          emit();
          return snapshot();
        case NetworkSyncFinalizeOutcome.cancelled:
          await _repository.recordAttemptFailure(
            server: server,
            generation: generation,
            failureCode: NetworkSyncFailureCode.interrupted,
          );
          final finished = await finishSafe(NetworkSyncStatus.cancelled);
          if (finished != null) job = finished;
          emit();
          return snapshot();
        case NetworkSyncFinalizeOutcome.configurationChanged:
        case NetworkSyncFinalizeOutcome.serverMissing:
        case NetworkSyncFinalizeOutcome.incomplete:
          final failure =
              result.failure ??
              const NetworkSyncFailure(NetworkSyncFailureCode.unknown);
          await _repository.recordAttemptFailure(
            server: server,
            generation: generation,
            failureCode: failure.code,
          );
          final finished = await finishSafe(
            NetworkSyncStatus.failed,
            failureCode: failure.code.name,
          );
          if (finished != null) job = finished;
          emit();
          return snapshot();
      }
    } on NetworkSyncCancelledException {
      final current = await _repository.getJobEntity(serverId);
      if (current == null ||
          current.generation != generation ||
          NetworkSyncStatus.parse(current.status) !=
              NetworkSyncStatus.running) {
        if (current != null) job = current;
        emit();
        return snapshot();
      }
      await _repository.recordAttemptFailure(
        server: server,
        generation: generation,
        failureCode: NetworkSyncFailureCode.interrupted,
      );
      final finished = await finishSafe(NetworkSyncStatus.cancelled);
      if (finished != null) job = finished;
      emit();
      return snapshot();
    } catch (e) {
      final failure = classifyNetworkSyncFailure(e, protocol: server.protocol);
      final current = await _repository.getJobEntity(serverId);
      if (current == null ||
          current.generation != generation ||
          NetworkSyncStatus.parse(current.status) !=
              NetworkSyncStatus.running) {
        if (current != null) job = current;
        emit();
        return snapshot();
      }
      await _repository.recordAttemptFailure(
        server: server,
        generation: generation,
        failureCode: failure.code,
      );
      final partial = context.incomplete && job!.songsProcessed > 0;
      final finished = await finishSafe(
        partial ? NetworkSyncStatus.partial : NetworkSyncStatus.failed,
        stage: NetworkSyncStage.parse(job!.stage),
        failureCode: failure.code.name,
      );
      if (finished != null) job = finished;
      emit();
      return snapshot();
    }
  }

  void _applyScanProgress(NetworkSyncJobEntity job, ScanProgress progress) {
    if (progress.currentFile != null && progress.currentFile!.isNotEmpty) {
      job.currentItem = progress.currentFile;
    }
    if (progress.totalFiles > 0) {
      job.totalItems = progress.totalFiles;
    }
    if (progress.filesProcessed > job.itemsProcessed) {
      job.itemsProcessed = progress.filesProcessed;
    }
  }
}
